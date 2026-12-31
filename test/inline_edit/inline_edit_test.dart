import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/typography.dart';
import 'package:ghostkey/editor/editor_controller.dart';
import 'package:ghostkey/inline_edit/answer.dart';
import 'package:ghostkey/inline_edit/inline_edit.dart';
import 'package:ghostkey/inline_edit/selected_text.dart';
import 'package:ghostkey/server/dto/inline_edit.dart';
import 'package:ghostkey/server/errors.dart';

const _chapter = 'He said nothing. The lamp went out before dawn. She ran home.\nNext.';
const _passage = 'The lamp went out before dawn.';

class _Calls extends InlineEditCalls {
  final asked = <({String text, List<String>? shown})>[];
  final picks = <({String before, String after})>[];
  Completer<Object> next = Completer();

  Future<T> _answer<T>() async => await next.future as T;

  @override
  Future<List<String>> rephrase(String projectId, SelectedText s, {List<String>? shown}) {
    asked.add((text: s.text, shown: shown));
    return _answer();
  }

  @override
  Future<List<ThesaurusAlternative>> thesaurus(String projectId, SelectedText s) => _answer();

  @override
  Future<String> formatDialogue(String projectId, SelectedText s) => _answer();

  @override
  Future<void> recordPick(String projectId, {required String before, required String after}) async =>
      picks.add((before: before, after: after));
}

void main() {
  late EditorController editor;
  late _Calls calls;
  late InlineEdit edit;
  late List<Object> explained;
  late bool explains;
  late List<TextEdit> edits;

  void open(String text, {TypographyMode typography = TypographyMode.curly}) {
    editor = EditorController(typography: typography, text: text);
    calls = _Calls();
    explained = [];
    explains = false;
    edit = InlineEdit(
      projectId: 'p',
      editor: editor,
      calls: calls,
      explain: (e) {
        explained.add(e);
        return explains;
      },
      onSpent: () {},
    );
    edits = [];
    editor.edits.listen(edits.add);
  }

  void select(String passage) {
    final at = editor.text.indexOf(passage);
    editor.textController.selection = TextSelection(baseOffset: at, extentOffset: at + passage.length);
  }

  Future<void> land(Object answer) async {
    calls.next.complete(answer);
    calls.next = Completer();
    await pumpEventQueue();
  }

  Future<void> refuse(Object error) async {
    calls.next.completeError(error);
    calls.next = Completer();
    await pumpEventQueue();
  }

  setUp(() => open(_chapter));
  tearDown(() {
    edit.dispose();
    editor.dispose();
  });

  test('a picked version takes the passage and nothing else, in the book\'s typography, as one edit', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    expect(edit.answer, isA<Asking>());
    expect(edit.offers.value, isEmpty);
    await land(['By dawn the lamp\'s light -- "gone".', 'Dark came.']);

    edit.pick((edit.answer! as Versions).versions.first);
    expect(editor.text, 'He said nothing. By dawn the lamp’s light — “gone”. She ran home.\nNext.');
    expect(edits, hasLength(1));
    expect(editor.caret, editor.text.indexOf(' She ran'));
    expect(calls.picks, [(before: _passage, after: 'By dawn the lamp\'s light -- "gone".')]);
    expect(edit.undoable, isTrue);
  });

  test('undo puts back the exact text in one edit, and the versions are there to pick again', () async {
    // Straight marks in a curly book: the author's own, and undo keeps them.
    open('He said "no" twice. Then he went.');
    select('He said "no" twice.');
    edit.ask(InlineEditKind.rephrase);
    await land(['One.', 'Two.']);
    edit.pick((edit.answer! as Versions).versions.first);
    expect(editor.text, 'One. Then he went.');

    edit.undo();
    expect(editor.text, 'He said "no" twice. Then he went.');
    expect(edits, hasLength(2));
    expect(edit.undoable, isFalse);
    edit.pick((edit.answer! as Versions).versions.last);
    expect(editor.text, 'Two. Then he went.');
    expect(calls.asked, hasLength(1));
  });

  test('the field\'s own undo is not retouched by the typography', () async {
    open('He said "no" twice. Then he went.');
    final before = editor.textController.value;
    select('He said "no" twice.');
    edit.ask(InlineEditKind.rephrase);
    await land(['One.']);
    edit.pick((edit.answer! as Versions).versions.first);
    expect(editor.inputFormatter.formatEditUpdate(editor.textController.value, before).text, before.text);
  });

  test('writing on ends the offer to undo', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    await land(['Dark came.']);
    edit.pick((edit.answer! as Versions).versions.first);
    editor.insertAt(0, 'X');
    expect(edit.undoable, isFalse);
    final text = editor.text;
    edit.undo();
    expect(editor.text, text);
  });

  test('text that changed while the answer was away is never written into', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    // A dictated chunk lands elsewhere; the passage stays selected.
    editor.insertAt(editor.text.length, ' More.', moveCaret: false);
    expect(edit.moved, isTrue);
    await land(['Dark came.']);
    expect(edit.answer, isNull);
    expect(edit.moved, isTrue);
    expect(editor.text, '$_chapter More.');
    // Asking again is about the text as it now stands.
    edit.ask(InlineEditKind.rephrase);
    expect(edit.moved, isFalse);
  });

  test('a pick that outlived its text writes nothing, even over the same words', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    await land(['Dark came.']);
    final version = (edit.answer! as Versions).versions.first;
    editor.insertAt(0, 'X');
    final text = editor.text;
    edit.pick(version);
    expect(editor.text, text);
    expect(edit.undoable, isFalse);
    expect(edit.moved, isTrue);
    expect(calls.picks, isEmpty);
  });

  test('an answer to an earlier selection is dropped', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    final first = calls.next;
    calls.next = Completer();
    select('She ran home.');
    edit.ask(InlineEditKind.rephrase);
    first.complete(['Wrong.']);
    await pumpEventQueue();
    expect(edit.answer, isA<Asking>());
    await land(['Home she ran.']);
    expect((edit.answer! as Versions).versions.single.text, 'Home she ran.');
  });

  test('another word takes its sentence', () async {
    select('lamp');
    expect(edit.offers.value, [InlineEditKind.thesaurus]);
    edit.ask(InlineEditKind.thesaurus);
    await land([
      const ThesaurusAlternative(word: 'lantern', sentence: 'The lantern went out before dawn.', note: 'older'),
    ]);
    final word = (edit.answer! as OtherWords).words.single;
    expect(word.note, 'older');
    edit.pick(word.rewrite);
    expect(editor.text, 'He said nothing. The lantern went out before dawn. She ran home.\nNext.');
    expect(calls.picks, isEmpty);
    edit.undo();
    expect(editor.text, _chapter);
    expect(editor.selection.textInside(editor.text), 'lamp');
    expect(edit.answer, isA<OtherWords>());
  });

  test('dialogue keeps the page\'s own way of parting paragraphs', () async {
    open('“Go” he said.\n“No.”\nEnd.');
    select('“Go” he said.\n“No.”');
    edit.ask(InlineEditKind.dialogue);
    await land('“Go,” he said.\n\n“No.”');
    edit.pick((edit.answer! as DialogueSet).rewrite!);
    expect(editor.text, '“Go,” he said.\n“No.”\nEnd.');
  });

  test('dialogue that comes back without its scene break is refused', () async {
    const text = '“Go” he said.\n\n***\n\n“No.”';
    open(text);
    select(text);
    edit.ask(InlineEditKind.dialogue);
    await land('“Go,” he said.\n\n“No.”');
    expect((edit.answer! as Failed).line, 'Nothing came back. Try again in a moment.');
    edit.ask(InlineEditKind.dialogue);
    await land('“Go,” he said.\n\n***\n\n“No.”');
    expect(edit.answer, isA<DialogueSet>());
  });

  test('a quotation mark right beside the selection is not written twice', () async {
    const text = '“Are you coming” she asked. “Not now.” He left.';
    open(text);
    select('“Are you coming” she asked. “Not now.');
    edit.ask(InlineEditKind.dialogue);
    await land('“Are you coming?” she asked.\n\n“Not now.”');
    edit.pick((edit.answer! as DialogueSet).rewrite!);
    expect(editor.text, '“Are you coming?” she asked.\n\n“Not now.” He left.');
    edit.undo();
    expect(editor.text, text);

    select('Not now.');
    edit.ask(InlineEditKind.rephrase);
    await land(['“Never.”', 'Never.']);
    expect([for (final v in (edit.answer! as Versions).versions) v.text], ['Never.', 'Never.']);

    // The mark the selection holds itself stays.
    select('“Not now.”');
    edit.ask(InlineEditKind.rephrase);
    await land(['“Never.”']);
    expect((edit.answer! as Versions).versions.single.text, '“Never.”');
  });

  test('dialogue already right is said to be, straight quotes or not', () async {
    open('“Go,” he said.');
    select('“Go,” he said.');
    edit.ask(InlineEditKind.dialogue);
    await land('"Go," he said.');
    expect((edit.answer! as DialogueSet).rewrite, isNull);
    expect(edit.offers.value, [InlineEditKind.rephrase]);
  });

  test('more versions go under the first, and the server is told which were shown', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    await land(['One.', 'Two.']);
    edit
      ..more()
      ..more();
    expect(calls.asked, hasLength(2));
    expect(calls.asked.last.shown, ['One.', 'Two.']);
    await land(['Three.']);
    final shown = edit.answer! as Versions;
    expect(shown.versions.map((v) => v.text), ['One.', 'Two.', 'Three.']);
    expect(shown.more, MoreVersions.ready);
    edit.more();
    await refuse(ServerError('network_error', 0));
    final kept = edit.answer! as Versions;
    expect(kept.versions, hasLength(3));
    expect(kept.more, MoreVersions.ended);
    expect(kept.failure, 'Could not reach the server. Check your connection.');
  });

  test('a failure leaves the text, says why, and can be asked again', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    await refuse(ServerError('upstream_error', 502));
    expect((edit.answer! as Failed).line, 'Nothing came back. Try again in a moment.');
    expect(edit.offers.value, [InlineEditKind.rephrase]);
    expect(editor.text, _chapter);
  });

  test('a refusal with a notice of its own leaves no line behind', () async {
    explains = true;
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    await refuse(ServerError('quota_exceeded', 402));
    expect(explained, hasLength(1));
    expect(edit.answer, isNull);
    expect(edit.offers.value, [InlineEditKind.rephrase]);
  });

  test('an answer that lands after the chapter closed is nobody\'s', () async {
    select(_passage);
    edit.ask(InlineEditKind.rephrase);
    final away = calls.next;
    edit.dispose();
    away.complete(['Late.']);
    await pumpEventQueue();
    expect(editor.text, _chapter);
    // For tearDown.
    open(_chapter);
  });
}
