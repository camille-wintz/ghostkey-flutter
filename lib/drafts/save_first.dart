import '../autosave/autosave.dart';
import '../autosave/draft_journal.dart';
import '../dictation/dictation_flow.dart';
import '../recovery/words.dart';
import '../server/dto/projects.dart';
import '../server/errors.dart';
import '../server/projects/api.dart';

/// Every word typed or spoken into the book is on the server when this
/// resolves; it throws when any is not. Run before the active draft changes:
/// the server still takes a write to a draft that is no longer active, so
/// words sent late would land in a manuscript the author has left, and a copy
/// made of this draft would be missing them.
Future<void> saveBeforeSwitch(String projectId, {DraftJournal? journal}) async {
  await endDictation();
  await Autosave.settleProject(projectId);

  // What an earlier page, or an earlier run of the app, could not send is
  // only on the phone. Read from the server, never the offline copy: with no
  // connection there is no switching.
  final book = await getProjectNow(projectId);
  final journals = journal ?? DraftJournal();
  for (final document in [...chaptersInTree(book.chapters), ...book.notes]) {
    final unsent = await journals.read(projectId, document.id);
    if (unsent == null) continue;
    await _send(projectId, document, unsent);
    await journals.delete(projectId, document.id);
  }
}

Future<void> _send(String projectId, DocumentSummary document, DocumentDraft unsent) async {
  final title = titleOf(document.filename);
  try {
    await putDocument(projectId, document.id, unsent.content, baseVersion: unsent.baseVersion);
  } on ServerError catch (e) {
    if (e.code != 'version_conflict') {
      throw StateError('"$title" has words on this phone that could not be saved. ${messageFor(e)}');
    }
    final held = await getDocument(projectId, document.id);
    if (held.content == unsent.content) return;
    throw StateError('"$title" was changed on another device while it had unsaved words on this phone. Open it first.');
  }
}
