import '../../autosave/autosave.dart';
import '../../autosave/draft_journal.dart';
import '../../server/dto/projects.dart';
import '../../server/projects/api.dart';
import '../../server/projects/recovery.dart';

/// The blank chapter the server starts a phone's book on (its
/// `STARTER_CHAPTER_FILENAME`), when it is all the book holds and nobody has
/// ever typed in it: still on its first version, with no words.
DocumentSummary? untouchedStarter(ProjectFull book) => switch (chaptersInTree(book.chapters)) {
  [final only] when only.filename == 'Chapter 1.md' && only.version == 1 && only.wordCount == 0 => only,
  _ => null,
};

/// Takes the untouched starter out of the way of a manuscript, so that one's
/// own "Chapter 1" keeps its name. Asks the server what the book holds now,
/// and leaves the chapter when this phone has text for it not yet sent.
/// Answers the chapter's id when it was removed, for [putStarterBack].
Future<String?> clearStarter(String projectId, {DraftJournal? journal}) async {
  final DocumentSummary? starter;
  try {
    await Autosave.settleProject(projectId);
    final book = await getProjectNow(projectId);
    starter = untouchedStarter(book);
    if (starter == null) return null;
    if (await (journal ?? DraftJournal()).read(projectId, starter.id) != null) return null;
    await deleteDocument(projectId, starter.id);
    try {
      await patchDraftChapters(projectId, book.project.activeDraftId, const [], baseVersion: book.draft.version);
    } catch (_) {
      // The tree names a chapter that is gone, which every reader skips.
    }
    return starter.id;
  } catch (_) {
    // A blank chapter left in place is no reason to refuse the manuscript.
    return null;
  }
}

/// Undoes [clearStarter] for an import that brought nothing in. Best-effort:
/// the chapter is blank, and stays among the book's deleted chapters.
Future<void> putStarterBack(String projectId, String documentId) async {
  try {
    await restoreDocument(projectId, documentId);
  } catch (_) {}
}
