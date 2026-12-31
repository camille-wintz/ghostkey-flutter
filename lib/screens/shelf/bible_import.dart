import '../../server/bible/api.dart';
import '../../server/dto/jobs.dart';
import '../../server/projects/api.dart';
import 'file_import.dart';

/// The shelf's other import: an author who keeps their world in a file of
/// their own and has no book yet. The new book opens with no chapters, and its
/// cards are in Veil.

/// The server picks its reader off the file's extension, so this list is the
/// contract (the desk's `BIBLE_EXTENSIONS`).
const List<String> bibleExtensions = ['docx', 'pdf', 'md', 'txt', 'csv', 'tsv', 'xlsx', 'json', 'zip'];

/// Pick a world bible and start a book called [title] with it: a bible's file
/// is rarely named for the book, so the author names it first.
///
/// Reading the file is followed here, while there is still an empty book to
/// take back if it fails. The book opens once the first cards are in it, and
/// Veil follows the rest (`bibleImportRunProvider`).
Future<FileImport> importBibleAsProject({
  required String title,
  required void Function(String line) onProgress,
  required bool Function() isAlive,
}) async {
  onProgress('Choosing a file…');
  final PickedFile? file;
  try {
    file = await pickImportFile(
      dialogTitle: 'Choose a world bible',
      extensions: bibleExtensions,
      wrongKind:
          'A world bible can come in as .docx, .pdf, .md or .txt, as a spreadsheet '
          '(.csv, .tsv or .xlsx), or as a .zip of those files.',
      tooBigAdvice: 'A bible that large is usually mostly pictures — save a copy without them and import that.',
    );
  } on ImportRefused catch (e) {
    return FileImportFailed(e.message);
  }
  if (file == null) return const FileImportCancelled();

  final (:name, extension: _, :bytes) = file;
  return importIntoNewBook(
    title: title,
    filename: name,
    send: (projectId) => importProjectBible(projectId, bytes, name),
    onProgress: onProgress,
    isAlive: isAlive,
    openable: _hasFiledCards,
    filed: _holdsCards,
  );
}

/// The run reads for the first half of its bar and files cards in the second,
/// each step of which is said after its cards are committed.
bool _hasFiledCards(JobSnapshot job) => (job.progress?.fraction ?? 0) > 0.5;

/// A bible that cannot be read back counts as holding some: a book is not
/// deleted on a guess.
Future<bool> _holdsCards(String projectId) async {
  try {
    return (await getBible(projectId)).entities.isNotEmpty;
  } catch (_) {
    return true;
  }
}
