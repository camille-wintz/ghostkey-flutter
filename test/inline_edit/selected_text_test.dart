import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/sentences.dart';
import 'package:ghostkey/core/word_changes.dart';
import 'package:ghostkey/inline_edit/selected_text.dart';

SelectedText? _select(String text, String passage) {
  final at = text.indexOf(passage);
  return SelectedText.of(
    TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: at, extentOffset: at + passage.length),
    ),
  );
}

String _sentenceOf(String text, String word) {
  final at = text.indexOf(word);
  final (:from, :to) = sentenceSpanning(text, at, at + word.length);
  return text.substring(from, to);
}

void main() {
  group('SelectedText', () {
    const text = 'First line.\nThe lamp went out. She ran, fast.\nLast line.';

    test('a passage loses the whitespace a drag picked up', () {
      final s = _select(text, ' went out. ')!;
      expect(s.text, 'went out.');
      expect(s.kinds, [InlineEditKind.rephrase]);
    });

    test('a word loses its punctuation, and knows its sentence and paragraph', () {
      final s = _select(text, 'fast.')!;
      expect(s.text, 'fast');
      expect(s.kinds, [InlineEditKind.thesaurus]);
      expect(text.substring(s.sentence.from, s.sentence.to), 'She ran, fast.');
      expect(s.around(s.sentence.from, s.sentence.to), (before: 'The lamp went out. ', after: ''));
    });

    test('a first or last line with no word in it is not part of the passage', () {
      expect(_select('The boat.\n\n“Are you coming” she said.', '.\n\n“Are you coming')!.text, '“Are you coming');
      expect(_select('One two.\n\n***\n\nThree.', 'One two.\n\n***')!.text, 'One two.');
      expect(_select('The boat.\n\nMara', '.\n\nMara')!.kinds, [InlineEditKind.thesaurus]);
      // One in the middle is the passage's own.
      expect(_select('One.\n***\nTwo.', 'One.\n***\nTwo.')!.text, 'One.\n***\nTwo.');
    });

    test('a selection made backwards is the same selection', () {
      const value = TextEditingValue(text: text, selection: TextSelection(baseOffset: 20, extentOffset: 16));
      expect(SelectedText.of(value)!.text, 'lamp');
    });

    test('nothing to ask about: a caret, a space, a row of stars', () {
      expect(SelectedText.of(const TextEditingValue(text: 'a', selection: TextSelection.collapsed(offset: 1))), isNull);
      expect(_select(text, ' '), isNull);
      expect(_select('one\n***\ntwo', '***'), isNull);
    });

    test('speech is offered its formatting first; what the server would refuse is not offered', () {
      expect(_select('"Go," he said.', '"Go," he said.')!.kinds, [InlineEditKind.dialogue, InlineEditKind.rephrase]);
      expect(_select('one\n— Va, dit-il.', '— Va, dit-il.')!.kinds.first, InlineEditKind.dialogue);
      final long = '"Go," he said. ' * 150;
      expect(_select(long, long)!.kinds, [InlineEditKind.dialogue]);
      final plain = 'He went on. ' * 150;
      expect(_select(plain, plain)!.kinds, isEmpty);
    });

    test('the windows stop at the paragraph and at the cap', () {
      final wide = 'Before.\n${'a ' * 900}middle one${' b' * 900}\nAfter.';
      final s = _select(wide, 'middle one')!;
      final (:before, :after) = s.around(s.from, s.to);
      expect(before.length, 1000);
      expect(after.length, 1000);
      expect(before.contains('Before'), isFalse);
    });
  });

  test('sentences: a small letter carries on, Chinese needs no space', () {
    expect(_sentenceOf('"Go!" he said. She went.', 'said'), '"Go!" he said.');
    expect(_sentenceOf('他走了。她留下。', '留下'), '她留下。');
    expect(_sentenceOf('No stop at all', 'stop'), 'No stop at all');
  });

  group('wordChanges', () {
    List<String> changed(String a, String b) => [
      for (final run in wordChanges(a, b))
        if (run.changed) run.text,
    ];

    test('marks whole words, and the text comes back whole', () {
      const a = 'He took an apple and finally left.';
      const b = 'He took a pear and eventually left.';
      expect(changed(a, b), ['a pear', 'eventually']);
      expect(wordChanges(a, b).map((r) => r.text).join(), b);
    });

    test('nothing for the same words in new paragraphs', () {
      expect(changed('one two three', 'one\n\ntwo three'), isEmpty);
    });

    test('removals, empty text and unrelated texts hold', () {
      expect(changed('one two three', 'one three'), isEmpty);
      expect(wordChanges('one', ''), isEmpty);
      expect(changed('', 'one two'), ['one two']);
      final a = [for (var i = 0; i < 3000; i++) 'a$i'].join(' ');
      final b = [for (var i = 0; i < 3000; i++) 'b$i'].join(' ');
      // Different texts altogether: nothing is marked.
      expect(changed(a, b), isEmpty);
    });
  });
}
