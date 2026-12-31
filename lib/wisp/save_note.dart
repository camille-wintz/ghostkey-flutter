import '../core/note_names.dart';
import '../server/dto/projects.dart';
import '../server/projects/api.dart';

/// Keep [text] as a new note in the book, last in its notes, named after
/// [name] or the next free "[name] 2". The book is read again first: the
/// notes' order is written whole, and the list a page holds may be old.
Future<void> saveNote(String projectId, {required String name, required String text}) async {
  final notes = (await getProject(projectId)).notes;
  final filename = '${uniqueNoteName(notes.map((n) => n.filename), name)}.md';
  final document = await createDocument(projectId, kind: DocumentKind.note, filename: filename, content: text);
  await patchProject(projectId, notes: [...notes, document.summary]);
}
