import '../client.dart';
import '../dto/json.dart';
import '../dto/search.dart';

/// POST /api/projects/{id}/semantic-search — passages of the book's chapters
/// closest in meaning to [query], best first. The first search after heavy
/// edits re-embeds what changed, so it can take a while.
Future<List<SemanticHit>> semanticSearch(String projectId, String query, {int topK = 12}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/semantic-search',
    method: 'POST',
    body: {'query': query, 'top_k': topK},
    timeout: const Duration(minutes: 2),
  );
  return asJsonList(res.jsonObject()['hits']).map(SemanticHit.fromJson).toList();
}
