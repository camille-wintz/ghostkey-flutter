import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/dictation/anchor.dart';
import 'package:ghostkey/editor/editor_controller.dart';
import 'package:ghostkey/scenes/scene_view.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/scenes.dart';
import 'package:ghostkey/server/errors.dart';

const _chapter = 'First.\n\nSecond.\n\nThird.';

Scene _scene(int position, int start, int end) =>
    Scene(id: 's$position', documentId: 'c', position: position, start: start, end: end, title: '');

/// Cut before each named word, the way the server keeps its ranges.
List<Scene> _cut(String text, [List<String> heads = const ['First', 'Second', 'Third']]) {
  final starts = [0, for (final h in heads.skip(1)) text.indexOf(h)];
  return [
    for (var i = 0; i < starts.length; i++) _scene(i, starts[i], i + 1 < starts.length ? starts[i + 1] : text.length),
  ];
}

DocumentDto _doc(String content, int version) => DocumentDto(
  summary: DocumentSummary(
    id: 'c',
    kind: DocumentKind.chapter,
    filename: 'one.md',
    version: version,
    wordCount: 0,
    updatedAt: '',
  ),
  projectId: 'p',
  content: content,
  createdAt: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late EditorController chapter;
  late SceneView view;
  late List<Scene> held;
  late int reads;
  late int settles;
  late List<(String, int, int)> moves;
  Object? saveFails;
  Object? moveFails;
  late List<Scene> Function() server;

  setUp(() {
    chapter = EditorController(typography: TypographyMode.none, text: _chapter);
    held = _cut(_chapter);
    reads = settles = 0;
    moves = [];
    saveFails = moveFails = null;
    server = () => _cut(chapter.text);
    view = SceneView(
      chapter: chapter,
      held: () => held,
      read: () async {
        reads++;
        return server();
      },
      settle: () async {
        settles++;
        if (saveFails case final e?) throw e;
      },
      moveStart: (id, {required start, required documentVersion}) async {
        moves.add((id, start, documentVersion));
        if (moveFails case final e?) throw e;
      },
    );
  });

  void type(String text, {int? caret}) => view.page.textController.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: caret ?? text.length),
  );

  test('write in one, move to another, return: every word in place', () async {
    expect(await view.open('s1'), isTrue);
    expect(reads, 0, reason: 'the chapter is as it was read');
    expect(view.page.text, 'Second.');
    type('Second, longer.');
    expect(chapter.text, 'First.\n\nSecond, longer.\n\nThird.');
    expect(chapter.caret, 'First.\n\nSecond, longer.'.length);

    expect(await view.open('s2'), isTrue);
    expect((settles, reads), (1, 1), reason: 'the ranges moved with the typing');
    expect(view.page.text, 'Third.');
    type('Third. End.');

    view.openWhole();
    expect(identical(view.page, chapter), isTrue);
    expect(chapter.text, 'First.\n\nSecond, longer.\n\nThird. End.');
    expect(chapter.caret, chapter.text.length);
  });

  test('ranges that do not fit the chapter are never sliced by', () async {
    held = [_scene(0, 0, 5), _scene(1, 5, 9)];
    expect(await view.open('s1'), isTrue);
    expect(reads, 1);
    expect(view.page.text, 'Second.');

    server = () => [_scene(0, 0, 5), _scene(2, 5, 9)];
    type('Second!');
    expect(await view.open('s2'), isFalse);
    expect(chapter.text, contains('Second!'));
  });

  test('a scene that is gone, and a save that fails, leave the page alone', () async {
    await view.open('s1');
    expect(await view.open('nope'), isFalse);
    expect(view.scene?.id, 's1');
    type('Second!');
    saveFails = Exception('offline');
    await expectLater(view.open('s2'), throwsException);
    expect(view.scene?.id, 's1');
    expect(view.page.text, 'Second!');
  });

  test('words landing while the scenes are read are read again', () async {
    await view.open('s0');
    type('First!');
    var landed = false;
    server = () {
      final scenes = _cut(chapter.text);
      if (!landed) {
        landed = true;
        chapter.insertAt(6, ' Late.');
      }
      return scenes;
    };
    expect(await view.open('s1'), isTrue);
    expect(reads, 2);
    expect(view.page.text, 'Second.');
  });

  test('a paragraph at the top of a scene is claimed once saved', () async {
    await view.open('s1');
    type('New.\n\nSecond.', caret: 4);
    view.saved(_doc('stale', 2));
    expect(moves, isEmpty);

    moveFails = ServerError('scene_moved', 409);
    view.saved(_doc(chapter.text, 3));
    await pumpEventQueue();
    // Refused: the next save carries it, moved by what was typed above since.
    view.openWhole();
    chapter.insertAt(0, 'Oh. ');
    moveFails = null;
    view.saved(_doc(chapter.text, 4));
    await pumpEventQueue();
    view.saved(_doc(chapter.text, 5));
    expect(moves, [('s1', 8, 3), ('s1', 12, 4)]);
  });

  test('the first scene has no boundary to claim, nor does typing further down', () async {
    await view.open('s0');
    type('New. First.');
    await view.open('s1');
    type('Second. More.');
    view.saved(_doc(chapter.text, 2));
    expect(moves, isEmpty);
  });

  test('the claim is still sent by the save that leaving makes', () async {
    await view.open('s1');
    type('New.\n\nSecond.', caret: 4);
    final text = chapter.text;
    view.dispose();
    view.saved(_doc(text, 2));
    expect(moves, [('s1', 8, 2)]);
  });

  test('dictation lands on the page, and still where it was said after moving on', () async {
    await view.open('s1');
    view.page.textController.selection = const TextSelection.collapsed(offset: 7);
    final anchor = DictationAnchor(chapter)..open();
    anchor.insertDictation('One more.');
    expect(view.page.text, 'Second. One more.');
    expect(view.page.caret, view.page.text.length);

    await view.open('s2');
    type('Third. Typed.', caret: 13);
    anchor.insertDictation('A late one.');
    expect(chapter.text, 'First.\n\nSecond. One more. A late one.\n\nThird. Typed.');
    expect(view.page.text, 'Third. Typed.');
    expect(view.page.caret, 13);
    type('Third. Typed on.');
    expect(chapter.text, endsWith('A late one.\n\nThird. Typed on.'));
  });

  test('an edit across the edge opens the chapter whole', () async {
    await view.open('s1');
    chapter.replaceRange(4, 10, 'x');
    expect(view.scene, isNull);
    expect(chapter.text, 'Firsxcond.\n\nThird.');
  });

  test('a replaced chapter is shown whole, and read before the next slice', () async {
    await view.open('s1');
    type('New. Second.', caret: 4);
    view.chapterReplaced();
    chapter.setText('First, old.\n\nSecond, old.\n\nThird.');
    expect(view.scene, isNull);
    view.saved(_doc(chapter.text, 2));
    expect(moves, isEmpty);
    await view.open('s1');
    expect(reads, 1);
    expect(view.page.text, 'Second, old.');
  });
}
