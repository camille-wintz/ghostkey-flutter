import '../autosave/draft_journal.dart';
import '../server/dto/projects.dart';
import '../server/errors.dart';
import '../server/projects/api.dart';
import '../server/projects/recovery.dart';

/// Keep the document as the server holds it where "Earlier versions" shows it,
/// before something else is written over it. The server keeps versions of
/// chapters only, so a note's text is set aside on this phone.
Future<void> keepPage(
  String projectId,
  String documentId, {
  required DocumentKind kind,
  required String content,
  required int version,
  DraftJournal? journal,
}) => switch (kind) {
  DocumentKind.chapter => keepChapterVersion(projectId, documentId),
  DocumentKind.note => (journal ?? DraftJournal()).keepAside(
    projectId,
    documentId,
    DocumentDraft(content: content, baseVersion: version, savedAt: DateTime.now().millisecondsSinceEpoch),
  ),
};

/// Send words that were typed against [baseVersion] and have come back from
/// the phone. When the document has changed since, what it changed to is kept
/// first and [onKept] called once the words have landed over it. [canTell] is
/// asked before that: with nobody there to be told, nothing is written over
/// and the refusal stands.
Future<DocumentDto> sendRestored(
  String projectId,
  String documentId,
  String content, {
  required int baseVersion,
  required bool Function() canTell,
  required void Function() onKept,
  DraftJournal? journal,
}) async {
  final ServerError refusal;
  try {
    return await putDocument(projectId, documentId, content, baseVersion: baseVersion);
  } on ServerError catch (e) {
    if (e.code != 'version_conflict' || !canTell()) rethrow;
    refusal = e;
  }
  final held = await getDocument(projectId, documentId);
  if (held.content == content) return held;
  // The connection went and this is the offline copy, not what refused us.
  if (held.version <= baseVersion) throw refusal;
  await keepPage(
    projectId,
    documentId,
    kind: held.summary.kind,
    content: held.content,
    version: held.version,
    journal: journal,
  );
  final landed = await putDocument(projectId, documentId, content, baseVersion: held.version);
  onKept();
  return landed;
}
