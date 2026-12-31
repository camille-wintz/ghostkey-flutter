import '../client.dart';
import '../dto/glossary.dart';
import '../dto/json.dart';

// A language card's words, and the two model reads that make its words from
// its rules and its rules from its words. The rules themselves are the card's
// dossier text, written through `patchBibleEntity`.

String _glossary(String projectId, String entityId) => '/api/projects/$projectId/bible/entities/$entityId/glossary';

/// The words, in the author's order. `not_found` for a card of another kind.
Future<List<GlossaryWord>> getGlossary(String projectId, String entityId) async {
  final res = await apiFetch(_glossary(projectId, entityId));
  return asJsonList(res.jsonObject()['words']).map(GlossaryWord.fromJson).toList();
}

/// Add up to [maxWordsPerAdd] words after the last one, and answer with the
/// whole glossary. A spelling already there is not added twice: its meaning
/// and note are filled where empty. `glossary_full` past 5,000.
Future<List<GlossaryWord>> addGlossaryWords(String projectId, String entityId, List<GlossaryWordInput> words) async {
  final res = await apiFetch(
    _glossary(projectId, entityId),
    method: 'POST',
    body: {'words': words.map((w) => w.toJson()).toList()},
  );
  return asJsonList(res.jsonObject()['words']).map(GlossaryWord.fromJson).toList();
}

/// Edit one word. Only what is passed is written.
Future<GlossaryWord> editGlossaryWord(
  String projectId,
  String entityId,
  String wordId, {
  String? word,
  String? meaning,
  String? note,
}) async {
  final res = await apiFetch(
    '${_glossary(projectId, entityId)}/$wordId',
    method: 'PATCH',
    body: {'word': ?word, 'meaning': ?meaning, 'note': ?note},
  );
  return GlossaryWord.fromJson(asJson(res.jsonObject()['word']));
}

Future<void> deleteGlossaryWord(String projectId, String entityId, String wordId) async {
  await apiFetch('${_glossary(projectId, entityId)}/$wordId', method: 'DELETE');
}

/// A word of the language for each of up to [maxMeaningsPerRead] meanings,
/// made from the rules and the words already kept. Stores nothing. Paid in
/// credits (`quota_exceeded`), on a plan with Veil (`plan_insufficient`).
Future<List<GlossaryWordInput>> translateMeanings(String projectId, String entityId, List<String> meanings) async {
  final res = await apiFetch(
    '${_glossary(projectId, entityId)}/translate',
    method: 'POST',
    body: {'meanings': meanings},
  );
  return asJsonList(res.jsonObject()['words']).map(GlossaryWordInput.fromJson).toList();
}

/// The language's rules, read off its words, as markdown. Stores nothing.
/// `no_words` under three words; paid and gated as [translateMeanings].
Future<String> deduceLanguageRules(String projectId, String entityId) async {
  final res = await apiFetch('${_glossary(projectId, entityId)}/rules', method: 'POST');
  return asString(res.jsonObject()['rules']).trim();
}
