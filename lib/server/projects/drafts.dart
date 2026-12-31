import '../client.dart';
import '../dto/drafts.dart';
import '../dto/json.dart';

// A book's drafts. Changing which one is active changes every chapter id at
// once, so nothing outside lib/drafts/switch.dart calls the two that do.

/// The book's drafts, oldest first.
Future<List<BookDraft>> listDrafts(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/drafts');
  return asJsonList(res.jsonObject()['drafts']).map(BookDraft.fromJson).toList();
}

/// Make a draft, and switch the book to it.
Future<void> createDraft(String projectId, NewDraft draft) async {
  await apiFetch('/api/projects/$projectId/drafts', method: 'POST', body: draft.toJson());
}

/// Switch the book to another of its drafts.
Future<void> activateDraft(String projectId, String draftId) async {
  await apiFetch('/api/projects/$projectId/active-draft', method: 'PUT', body: {'draft_id': draftId});
}

Future<void> renameDraft(String projectId, String draftId, String name) async {
  await apiFetch('/api/projects/$projectId/drafts/$draftId', method: 'PATCH', body: {'name': name});
}

/// Delete a draft and its chapters. The active one and the last one are
/// refused (`draft_is_active`, `last_draft`).
Future<void> deleteDraft(String projectId, String draftId) async {
  await apiFetch('/api/projects/$projectId/drafts/$draftId', method: 'DELETE');
}
