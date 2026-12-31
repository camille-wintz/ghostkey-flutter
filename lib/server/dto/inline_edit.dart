import 'json.dart';

/// The server's caps on what a selection sends (openapi `/rephrase`,
/// `/thesaurus`, `/format-dialogue`).
const int maxRephrasePassage = 1500;
const int maxRephraseShown = 20;
const int maxThesaurusWord = 64;
const int maxThesaurusSentence = 1500;
const int maxDialoguePassage = 20000;

/// The text either side of a selection, sent along for context.
const int maxInlineWindow = 1000;

/// One substitute for a word, in its sentence.
class ThesaurusAlternative {
  const ThesaurusAlternative({required this.word, required this.sentence, required this.note});
  final String word;

  /// The whole sentence with [word] in place and whatever it forced moved.
  final String sentence;

  /// At most four words on what shifts with this choice; empty when nothing does.
  final String note;

  factory ThesaurusAlternative.fromJson(Json json) => ThesaurusAlternative(
    word: asString(json['word']),
    sentence: asString(json['sentence']),
    note: asString(json['note']),
  );
}
