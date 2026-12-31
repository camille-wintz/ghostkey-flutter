import 'dart:math';

import 'package:flutter/services.dart';

import '../core/sentences.dart';
import '../server/dto/inline_edit.dart';

/// What can be asked for a selection.
enum InlineEditKind { dialogue, rephrase, thesaurus }

final RegExp _letter = RegExp(r'\p{L}', unicode: true);
final RegExp _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);
final RegExp _space = RegExp(r'\s');

/// Speech: quotation marks, or a line opened by a dash as French and Spanish
/// novels open it. The server asks the same and refuses a passage without.
final RegExp _speech = RegExp(
  r'''["“”„«»「」]|(?:^|\s)['‘](?=\p{L})|^\s*[-–—]\s*(?=\p{L})''',
  multiLine: true,
  unicode: true,
);

/// The lines of [text] with no word in them: a scene break, a lone mark.
List<String> wordlessLines(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty && !_wordChar.hasMatch(line)) line.trim(),
];

/// What the author has selected, and the chapter it was selected in: an answer
/// is about this and nothing else, so it is only ever written back into this.
class SelectedText {
  const SelectedText._(this.document, this.from, this.to, this.isWord);

  /// The whole chapter as it stood.
  final String document;

  /// The selection without the whitespace a drag picks up at either end; for
  /// one word, without the comma or full stop beside it too.
  final int from;
  final int to;

  /// One word, or anything more.
  final bool isWord;

  String get text => document.substring(from, to);

  /// Null when nothing worth asking about is selected.
  static SelectedText? of(TextEditingValue value) {
    final TextEditingValue(text: document, :selection) = value;
    if (!selection.isValid || selection.isCollapsed || selection.end > document.length) return null;
    var (:from, :to) = _withoutWordlessEdges(document, selection.start, selection.end);
    if (from == to) return null;
    final text = document.substring(from, to);
    if (!_wordChar.hasMatch(text)) return null;
    if (_space.hasMatch(text)) return SelectedText._(document, from, to, false);
    final chars = _wordChar.allMatches(text);
    to = from + chars.last.end;
    from += chars.first.start;
    return SelectedText._(document, from, to, _letter.hasMatch(text));
  }

  /// `[start, end)` without the whitespace at either end, nor a first or last
  /// line with no word in it: a drag from the end of a paragraph takes its full
  /// stop along, which is not part of the passage and would be lost with it.
  static SentenceRange _withoutWordlessEdges(String document, int start, int end) {
    var (:from, :to) = trimRange(document, start, end);
    while (from < to) {
      final text = document.substring(from, to);
      final first = text.indexOf('\n');
      if (first < 0) break;
      final last = text.lastIndexOf('\n');
      if (!_wordChar.hasMatch(text.substring(0, first))) {
        (:from, :to) = trimRange(document, from + first, to);
      } else if (!_wordChar.hasMatch(text.substring(last))) {
        (:from, :to) = trimRange(document, from, from + last);
      } else {
        break;
      }
    }
    return (from: from, to: to);
  }

  /// What this selection can be asked, the likeliest first: a passage of
  /// dialogue is selected for its dialogue. Nothing the server would refuse
  /// for its length.
  List<InlineEditKind> get kinds {
    final length = to - from;
    if (isWord) {
      final fits = length <= maxThesaurusWord && sentence.to - sentence.from <= maxThesaurusSentence;
      return [if (fits) InlineEditKind.thesaurus];
    }
    return [
      if (length <= maxDialoguePassage && _speech.hasMatch(text)) InlineEditKind.dialogue,
      if (length <= maxRephrasePassage) InlineEditKind.rephrase,
    ];
  }

  int get paragraphFrom => from == 0 ? 0 : document.lastIndexOf('\n', from - 1) + 1;

  int get _paragraphTo {
    final end = document.indexOf('\n', to);
    return end < 0 ? document.length : end;
  }

  /// The sentence the selection sits in, in the document's offsets.
  SentenceRange get sentence {
    final start = paragraphFrom;
    final found = sentenceSpanning(document.substring(start, _paragraphTo), from - start, to - start);
    return (from: start + found.from, to: start + found.to);
  }

  /// The paragraph's text before [at] and after [end], cut to what the server
  /// takes.
  ({String before, String after}) around(int at, int end) => (
    before: document.substring(max(paragraphFrom, at - maxInlineWindow), at),
    after: document.substring(end, min(_paragraphTo, end + maxInlineWindow)),
  );

  @override
  bool operator ==(Object other) =>
      other is SelectedText && other.from == from && other.to == to && other.document == document;

  @override
  int get hashCode => Object.hash(from, to, document.length);
}
