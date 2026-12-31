import '../../server/dto/jobs.dart';
import '../../server/projects/api.dart';
import 'file_import.dart';

/// A manuscript arriving from a desk: a `.docx`, an `.epub`, a `.pdf`, a
/// `.txt` or a `.md` picked on the phone becomes a new project whose chapters are split
/// out of the document's headings, or the book's table of contents.

/// What the picker offers, and the content type each is sent under. The server
/// reads the bytes, not the type. A `.json` is no manuscript — it is offered
/// because it is usually a Claude or ChatGPT chat export, which the server
/// refuses as a book and hands to the chat instead (`chat_handoff`).
const Map<String, String> _mimeTypes = {
  'docx': docxMime,
  'epub': epubMime,
  'pdf': 'application/pdf',
  'txt': 'text/plain',
  'md': 'text/markdown',
  'json': 'application/json',
};

/// Opens the picker on the manuscripts the server reads. Null when it was
/// closed; throws an [ImportRefused] for a file that cannot be sent.
Future<PickedFile?> pickManuscript() => pickImportFile(
  dialogTitle: 'Choose a manuscript',
  extensions: _mimeTypes.keys.toList(),
  wrongKind:
      'That is not a manuscript this can read. Ghostkey imports .docx files — the format '
      'Word, Pages and Google Docs all export — .epub books, .pdf, .txt and .md files.',
  tooBigAdvice: 'A manuscript that large is usually carrying images — save a copy without them and import that.',
);

/// Start the import of a picked manuscript into a book that exists.
Future<JobSnapshot> sendManuscript(String projectId, PickedFile file) async =>
    (await importProjectDocx(projectId, file.bytes, file.name, mimeType: _mimeTypes[file.extension]!)).job;

/// Pick a manuscript file, make a project of it, and follow the import to the
/// end. The book is named after its file.
Future<FileImport> importDocxAsProject({
  required void Function(String line) onProgress,
  required bool Function() isAlive,
}) async {
  onProgress('Choosing a file…');
  final PickedFile? file;
  try {
    file = await pickManuscript();
  } on ImportRefused catch (e) {
    return FileImportFailed(e.message);
  }
  if (file == null) return const FileImportCancelled();

  final picked = file;
  return importIntoNewBook(
    title: _titleFrom(picked.name),
    filename: picked.name,
    send: (projectId) => sendManuscript(projectId, picked),
    onProgress: onProgress,
    isAlive: isAlive,
  );
}

/// "The Hollow Crown - final draft (2).docx" → "The Hollow Crown - final draft".
String _titleFrom(String filename) {
  final stem = filename.replaceAll(RegExp(r'\.(docx|epub|pdf|txt|md|json)$', caseSensitive: false), '').trim();
  return stem.isEmpty ? 'Imported manuscript' : stem;
}
