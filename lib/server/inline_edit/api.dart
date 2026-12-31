import '../client.dart';
import '../dto/inline_edit.dart';
import '../dto/json.dart';

// The rewrites an author asks for on a selection. The server reads no
// document: it answers with the text that goes into a range, and the editor
// puts it there. Each is paid in credits (`quota_exceeded`) under the
// `apparition.inline_edit` capability (`plan_insufficient`); the pick is free.

String _project(String projectId) => '/api/projects/$projectId';

/// Up to five versions of [text]. With [shown], the ones already on screen,
/// five more unlike them.
Future<List<String>> rephrase(
  String projectId, {
  required String text,
  required String before,
  required String after,
  List<String>? shown,
}) async {
  final res = await apiFetch(
    '${_project(projectId)}/rephrase',
    method: 'POST',
    body: {'text': text, 'before': before, 'after': after, 'shown': ?shown},
  );
  return [for (final a in asJsonList(res.jsonObject()['alternatives'])) asString(a['text'])];
}

/// Keep which version the author took, so their next rephrase knows.
Future<void> recordRephrasePick(String projectId, {required String before, required String after}) async {
  await apiFetch('${_project(projectId)}/rephrase/picks', method: 'POST', body: {'before': before, 'after': after});
}

/// Other words for [word], which starts at [offset] in [sentence].
Future<List<ThesaurusAlternative>> thesaurus(
  String projectId, {
  required String word,
  required String sentence,
  required int offset,
  required String before,
  required String after,
}) async {
  final res = await apiFetch(
    '${_project(projectId)}/thesaurus',
    method: 'POST',
    body: {'word': word, 'sentence': sentence, 'offset': offset, 'before': before, 'after': after},
  );
  return asJsonList(res.jsonObject()['alternatives']).map(ThesaurusAlternative.fromJson).toList();
}

/// The same words with their dialogue laid out, paragraphs parted by an empty
/// line.
Future<String> formatDialogue(String projectId, String text) async {
  final res = await apiFetch('${_project(projectId)}/format-dialogue', method: 'POST', body: {'text': text});
  return asString(res.jsonObject()['text']);
}
