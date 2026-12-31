import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/splice.dart';
import 'package:ghostkey/scenes/scene_slice.dart';

const _chapter = 'First.\n\nSecond.\n\nThird.';

void main() {
  final second = SceneRange.open(_chapter, 8, 17);

  test('a scene opens without the blank lines that close it', () {
    expect(second.textIn(_chapter), 'Second.');
    expect((second.start, second.shown, second.end), (8, 15, 17));
  });

  test('what is written lands in exactly the slice, seam kept', () {
    final next = writeSlice(_chapter, second, 'Second, longer.');
    expect(next.chapter, 'First.\n\nSecond, longer.\n\nThird.');
    expect(next.range.textIn(next.chapter), 'Second, longer.');
    expect(next.range.end, next.chapter.indexOf('Third'));
  });

  test('a scene emptied and written again never touches its neighbours', () {
    final emptied = writeSlice(_chapter, second, '');
    expect(emptied.chapter, 'First.\n\n\n\nThird.');
    expect(writeSlice(emptied.chapter, emptied.range, 'Back.').chapter, 'First.\n\nBack.\n\nThird.');
  });

  test('a scene cut with no blank line gets one before the next', () {
    const run = 'One.Two.';
    expect(writeSlice(run, SceneRange.open(run, 0, 4), 'One!').chapter, 'One!\n\nTwo.');
  });

  test('the last scene gets no seam', () {
    final last = SceneRange.open(_chapter, 17, _chapter.length);
    expect(writeSlice(_chapter, last, 'Third. More.').chapter, 'First.\n\nSecond.\n\nThird. More.');
  });

  test('text at the top is told from text further down', () {
    expect(typedAtTop('Abc', 'New.\n\nAbc'), isTrue);
    expect(typedAtTop('Abc', 'AAbc'), isTrue);
    expect(typedAtTop('', 'x'), isTrue);
    expect(typedAtTop('Abc', 'Abcd'), isFalse);
    expect(typedAtTop('Abc', 'bc'), isFalse);
  });

  group('an edit under the open scene', () {
    SceneRange? after(int from, int to, int length) =>
        followSplice(second, (from: from, to: to, length: length), _chapter.length);
    (int, int, int)? at(SceneRange? r) => r == null ? null : (r.start, r.shown, r.end);

    test('above moves it, below leaves it', () {
      expect(at(after(6, 6, 5)), (13, 20, 22));
      expect(at(after(0, 3, 0)), (5, 12, 14));
      expect(at(after(17, 17, 5)), (8, 15, 17));
      expect(at(after(20, 22, 0)), (8, 15, 17));
    });

    test('inside grows it, and in the seam is brought onto the page', () {
      expect(at(after(15, 15, 6)), (8, 21, 23));
      expect(at(after(16, 16, 6)), (8, 22, 23));
    });

    test('across an edge leaves no telling', () {
      expect(after(5, 10, 0), isNull);
      expect(after(12, 19, 1), isNull);
    });

    test('at the end of a last scene is its own', () {
      final last = SceneRange.open(_chapter, 17, _chapter.length);
      final end = _chapter.length;
      expect(at(followSplice(last, (from: end, to: end, length: 4), end)), (17, end + 4, end + 4));
    });
  });

  test('two texts differ in one stretch', () {
    expect(spliceBetween('abcd', 'abXcd'), (from: 2, to: 2, length: 1));
    expect(spliceBetween('aaa', 'aa'), (from: 2, to: 3, length: 0));
    expect(spliceBetween('same', 'same'), (from: 4, to: 4, length: 0));
  });
}
