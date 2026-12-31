import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../server/dto/jobs.dart';
import '../../server/dto/media.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../server/jobs/progress_line.dart';
import '../../server/jobs/run_job.dart';
import '../../server/projects/api.dart';

/// A book started from a file: the half the manuscript import and the world
/// bible import share.
///
/// The server's import routes are additive — they import into a project that
/// already exists and never make one — so "start a book from a file" is three
/// steps here, and the middle one can fail after the first has already
/// written a row. That is the whole reason this is a module rather than a
/// handler: the empty project has to be cleaned up, and a half-imported book
/// left on someone's shelf is worse than an import that plainly failed.

/// The size the server refuses at (`IMPORT_MAX_BYTES`). Checked here as well
/// so a 40 MB file is a sentence rather than a long upload ending in a 413.
const int _maxBytes = 20 * 1024 * 1024;

sealed class FileImport {
  const FileImport();
}

/// The picker closed with nothing chosen. Not a failure, and says nothing.
class FileImportCancelled extends FileImport {
  const FileImportCancelled();
}

class FileImportFailed extends FileImport {
  const FileImportFailed(this.message, {this.kept = false, this.handoff});
  final String message;

  /// The import stopped partway with something already in the book, so the book
  /// is on the shelf.
  final bool kept;

  /// The server could not read the file but its library could: the book was
  /// kept, with the file in its library, for its chat to bring in by hand.
  final ImportHandoff? handoff;
}

/// A kept book and the file its chat can import.
typedef ImportHandoff = ({ProjectMeta project, ChatHandoff file});

class FileImportDone extends FileImport {
  const FileImportDone(this.project);
  final ProjectMeta project;
}

/// How long to follow the import before giving up on watching it. The job
/// keeps running on the server either way — this is patience, not a deadline —
/// but a hundred-chapter book is minutes, so it is generous.
const Duration _watchTimeout = Duration(minutes: 10);

typedef PickedFile = ({String name, String extension, Uint8List bytes});

/// Opens the picker on [extensions] and reads what was chosen. Null when it
/// was closed; throws an [ImportRefused] for a file that cannot be sent.
Future<PickedFile?> pickImportFile({
  required String dialogTitle,
  required List<String> extensions,
  required String wrongKind,
  required String tooBigAdvice,
}) async {
  final PlatformFile? file;
  try {
    file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      // `custom` + an extension list rather than a mime type: Android's
      // document picker takes the extension, and a .docx offered by Drive or
      // by a mail attachment arrives under half a dozen different mime types.
      type: FileType.custom,
      allowedExtensions: extensions,
    );
  } catch (e) {
    throw ImportRefused('The file picker would not open. $e');
  }
  if (file == null) return null;

  final extension = file.extension?.toLowerCase();
  if (extension == null || !extensions.contains(extension)) throw ImportRefused(wrongKind);

  // Asked before the bytes are read: the file that has to be refused is the
  // big one, and reading it first to find out how big it is puts a phone's
  // whole memory behind the answer.
  int size;
  try {
    size = await file.length();
  } catch (e) {
    throw ImportRefused('That file could not be read. $e');
  }
  if (size <= 0) throw const ImportRefused('That file is empty.');
  if (size > _maxBytes) {
    throw ImportRefused(
      'That document is ${(size / (1024 * 1024)).toStringAsFixed(1)} MB, and the import '
      'takes up to ${_maxBytes ~/ (1024 * 1024)} MB. $tooBigAdvice',
    );
  }

  try {
    return (name: file.name, extension: extension, bytes: await file.readAsBytes());
  } catch (e) {
    throw ImportRefused('That file could not be read. $e');
  }
}

/// A file turned away on the phone, before there was a project to clean up.
class ImportRefused implements Exception {
  const ImportRefused(this.message);
  final String message;
}

/// Makes a project called [title], starts the import with [send], and follows
/// its job. A project the import put nothing in is deleted again.
///
/// The book is ready to open when the job ends, or as soon as [openable] says
/// so of a snapshot. [filed] answers, for a job that failed, whether it had
/// put anything in the book first; without one it never has.
///
/// [onProgress] is called with a line to put under the button. [isAlive] lets
/// the caller stop the watch when the screen goes away; the import itself is
/// server-side and finishes regardless.
Future<FileImport> importIntoNewBook({
  required String title,
  required String filename,
  required Future<JobSnapshot> Function(String projectId) send,
  required void Function(String line) onProgress,
  required bool Function() isAlive,
  bool Function(JobSnapshot job)? openable,
  Future<bool> Function(String projectId)? filed,
}) async {
  onProgress('Making the project…');
  final ProjectMeta project;
  try {
    project = await _createUnderAFreeName(title);
  } catch (e) {
    return FileImportFailed(messageFor(e));
  }

  try {
    onProgress('Sending $filename…');
    final started = await send(project.id);
    onProgress(progressLine(started.progress) ?? 'Reading the document…');

    var open = false;
    final outcome = await awaitJob(
      project.id,
      started,
      JobWatch(
        timeout: _watchTimeout,
        isAlive: () => !open && isAlive(),
        onSnapshot: (job) {
          open = openable?.call(job) ?? false;
          final line = progressLine(job.progress);
          if (line != null) onProgress(line);
        },
      ),
    );

    final failure = switch (outcome) {
      JobFinished(job: JobSnapshot(status: JobStatus.error, :final errorDetail)) =>
        errorDetail ?? 'The import did not finish.',
      JobFinished(job: JobSnapshot(status: JobStatus.cancelled)) => 'The import was cancelled.',
      // Done, or still being written on the server: the project is real and
      // the rest will be in it, so opening it is the honest end of both.
      JobFinished() || JobAbandoned() || JobTimedOut() => null,
    };
    if (failure == null) return FileImportDone(project);
    if (await filed?.call(project.id) ?? false) {
      return FileImportFailed('$failure What it brought in before that is in the new book.', kept: true);
    }
    await _discard(project.id);
    return FileImportFailed(failure);
  } catch (e) {
    // The file is in this book's library, so the book stays: its chat is
    // where the import goes on from here.
    if (e case ServerError(chatHandoff: final file?)) {
      return FileImportFailed(messageFor(e), handoff: (project: project, file: file));
    }
    await _discard(project.id);
    return FileImportFailed(messageFor(e));
  }
}

/// Project names are unique per account, and importing the same file twice is
/// a thing people do — a revised manuscript exported under the name it had
/// before. So a collision gets a number rather than an error, the way a
/// download folder does; the displayed title is left alone.
Future<ProjectMeta> _createUnderAFreeName(String title) async {
  final base = slugifyProjectName(title);
  for (var attempt = 0; ; attempt++) {
    final name = attempt == 0 ? base : '${base}_${attempt + 1}';
    try {
      return await createProject(name: name, title: title);
    } on ServerError catch (e) {
      if (e.code != 'name_taken' || attempt >= 20) rethrow;
    }
  }
}

/// Take back the empty project an import never filled. Best-effort: a project
/// that will not delete is a strange shelf entry, not a reason to replace the
/// error the author actually needs to read.
Future<void> _discard(String projectId) async {
  try {
    await deleteProject(projectId);
  } catch (_) {}
}

/// The project's `name` — its filename-shaped identifier, as distinct from the
/// title it is displayed under.
String slugifyProjectName(String title) {
  final slug = title.replaceAll(RegExp(r'[^\w\s.-]'), '').replaceAll(RegExp(r'\s+'), '_');
  final cut = slug.length > 60 ? slug.substring(0, 60) : slug;
  return cut.isEmpty ? 'project' : cut;
}
