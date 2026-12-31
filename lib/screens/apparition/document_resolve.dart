import '../../server/dto/projects.dart';

/// A rename the room made that the project read has not caught up with.
///
/// The active chapter is held by FILENAME, and a rename changes the filename
/// before the refetched tree can name the document by it. Without this the
/// editor would resolve the new name to nothing for a frame, drop the open
/// document and reload it — flushing and re-fetching a chapter the author is
/// still typing in. Both the title block and the drawer note their rename
/// here, and so does a move, which renumbers "Chapter 3" to its new place.
/// The resolver asks it first: until the refetch, the new number is still
/// another chapter's name in the tree. Forgotten when a document is opened.
class RecentRename {
  String? _documentId;
  String? _filename;

  void note(String documentId, String filename) {
    _documentId = documentId;
    _filename = filename;
  }

  void forget() {
    _documentId = null;
    _filename = null;
  }

  String? idFor(String filename) => filename == _filename ? _documentId : null;
}

/// The document a filename names, in the chapter tree or the notes.
String? resolveDocumentId(ProjectFull data, String filename, [RecentRename? recent]) {
  final renamed = recent?.idFor(filename);
  if (renamed != null) return renamed;
  for (final entry in data.chapters) {
    switch (entry) {
      case DocumentSummary():
        if (entry.filename == filename) return entry.id;
      case ChapterGroup():
        for (final doc in entry.chapters) {
          if (doc.filename == filename) return doc.id;
        }
    }
  }
  for (final note in data.notes) {
    if (note.filename == filename) return note.id;
  }
  return null;
}
