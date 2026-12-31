import '../client.dart';
import '../dto/json.dart';
import '../dto/snippets.dart';

/// GET /api/projects/{id}/snippets — the passages the author kept from their
/// chapters, newest first.
Future<List<Snippet>> listSnippets(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/snippets');
  return asJsonList(res.jsonObject()['snippets']).map(Snippet.fromJson).toList();
}
