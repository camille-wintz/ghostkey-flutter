import 'json.dart';

/// The server's caps on a word and on its two reads (openapi
/// `GlossaryWordInput`, the glossary POST, `glossary/translate`).
const int maxGlossaryWord = 200;
const int maxGlossaryMeaning = 500;
const int maxGlossaryNote = 2000;
const int maxWordsPerAdd = 200;
const int maxMeaningsPerRead = 60;

/// A word of an invented language as it is added or suggested: the
/// language's spelling, what it means in the author's language, and a note.
class GlossaryWordInput {
  const GlossaryWordInput({required this.word, this.meaning = '', this.note = ''});
  final String word;
  final String meaning;
  final String note;

  factory GlossaryWordInput.fromJson(Json json) =>
      GlossaryWordInput(word: asString(json['word']), meaning: asString(json['meaning']), note: asString(json['note']));

  Json toJson() => {'word': word, 'meaning': meaning, 'note': note};
}

/// One word a language card holds.
class GlossaryWord {
  const GlossaryWord({
    required this.id,
    required this.word,
    required this.meaning,
    required this.note,
    required this.sortIndex,
  });
  final String id;
  final String word;
  final String meaning;
  final String note;
  final int sortIndex;

  factory GlossaryWord.fromJson(Json json) => GlossaryWord(
    id: asString(json['id']),
    word: asString(json['word']),
    meaning: asString(json['meaning']),
    note: asString(json['note']),
    sortIndex: asInt(json['sort_index']),
  );
}
