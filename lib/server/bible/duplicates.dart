import '../client.dart';
import '../dto/json.dart';

/// Two cards of the series, by id, that may be one thing.
typedef DuplicatePair = ({String a, String b});

String _duplicates(String projectId) => '/api/projects/$projectId/bible/duplicates';

List<DuplicatePair> _pairs(Json json) => [
  for (final pair in asJsonList(json['pairs'])) (a: asString(pair['a']), b: asString(pair['b'])),
];

/// The cards that may be one thing: same kind, names matching loosely (case,
/// accents, a leading article, a plural). Pairs the author said are different
/// are left out.
Future<List<DuplicatePair>> listDuplicateCards(String projectId) async {
  final res = await apiFetch(_duplicates(projectId));
  return _pairs(res.jsonObject());
}

/// One thing: [keepId] stays whole and [dropId] is deleted, its names,
/// chapters, pictures and the ties others have to it joining the one kept.
/// Answers with the pairs still open. `not_found` when either card is gone.
Future<List<DuplicatePair>> mergeDuplicateCards(String projectId, {required String keepId, required String dropId}) =>
    _answer(projectId, {'action': 'merge', 'keep': keepId, 'drop': dropId});

/// Two things: the pair is never asked about again. Answers with the pairs
/// still open.
Future<List<DuplicatePair>> markCardsDistinct(String projectId, DuplicatePair pair) =>
    _answer(projectId, {'action': 'distinct', 'a': pair.a, 'b': pair.b});

Future<List<DuplicatePair>> _answer(String projectId, Json body) async {
  final res = await apiFetch(_duplicates(projectId), method: 'POST', body: body);
  return _pairs(res.jsonObject());
}
