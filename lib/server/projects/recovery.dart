import '../client.dart';
import '../dto/json.dart';
import '../dto/projects.dart';
import '../dto/versions.dart';

// Reading and bringing back what a book used to be. None of it is mirrored:
// history is asked for, online, or not at all.

/// A chapter's saved versions, newest first.
Future<List<ChapterVersion>> listChapterVersions(String projectId, String documentId) async {
  final res = await apiFetch('/api/projects/$projectId/documents/$documentId/versions');
  return asJsonList(res.jsonObject()['versions']).map(ChapterVersion.fromJson).toList();
}

/// Keep the chapter as the server holds it among its versions, whatever the
/// autosave's hundred-word gate last kept. Asked before a restore replaces it.
Future<void> keepChapterVersion(String projectId, String documentId) async {
  await apiFetch('/api/projects/$projectId/documents/$documentId/versions', method: 'POST');
}

/// The book's tagged versions, newest first.
Future<List<ProjectVersion>> listProjectVersions(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/versions');
  return asJsonList(res.jsonObject()['versions']).map(ProjectVersion.fromJson).toList();
}

/// The chapters a tagged version holds, in its reading order.
Future<List<ProjectVersionChapter>> getProjectVersionChapters(String projectId, String versionId) async {
  final res = await apiFetch('/api/projects/$projectId/versions/$versionId');
  return asJsonList(res.jsonObject()['chapters']).map(ProjectVersionChapter.fromJson).toList();
}

/// Tag the active draft as it stands. A book holds fifty; past that the
/// server answers 409 `version_limit`.
Future<void> createProjectVersion(String projectId, String name) async {
  await apiFetch('/api/projects/$projectId/versions', method: 'POST', body: {'name': name});
}

Future<void> deleteProjectVersion(String projectId, String versionId) async {
  await apiFetch('/api/projects/$projectId/versions/$versionId', method: 'DELETE');
}

/// Bring a tagged version back as a new draft and switch the book to it. The
/// draft being written in stays, as another draft.
Future<void> restoreProjectVersion(String projectId, String versionId) async {
  await apiFetch('/api/projects/$projectId/versions/$versionId/restore', method: 'POST');
}

/// The book's deleted chapters, last deleted first.
Future<List<DeletedChapter>> listDeletedChapters(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/deleted-chapters');
  return asJsonList(res.jsonObject()['chapters']).map(DeletedChapter.fromJson).toList();
}

/// A deleted chapter's text. Its own read rather than `getDocument`, which
/// would keep the chapter in the offline mirror as if it were in the book.
Future<String> readDeletedChapter(String projectId, String documentId) async {
  final res = await apiFetch('/api/projects/$projectId/documents/$documentId');
  return DocumentDto.fromJson(asJson(res.jsonObject()['document'])).content;
}

/// Undo a delete: the chapter returns to the end of its own draft.
Future<DocumentDto> restoreDocument(String projectId, String documentId) async {
  final res = await apiFetch('/api/projects/$projectId/documents/$documentId/restore', method: 'POST');
  return DocumentDto.fromJson(asJson(res.jsonObject()['document']));
}
