import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/corkboard/board_math.dart';
import 'package:ghostkey/server/dto/corkboard.dart';

BoardBlock note(String id, double x, double y, {String? under}) =>
    BoardBlock(id: id, note: id, x: x, y: y, width: 220, z: 0, plugged: under == null ? null : Plug(under, Slot.right));

void main() {
  test('a grown idea lands right of its parent, under its branches', () {
    final root = note('root', 0, 0);
    final kid = note('kid', 292, 0, under: 'root');
    final at = grownAt([root, kid], root, {'kid': 60});
    expect(at.x, 292);
    expect(at.y, 80);
    expect(grownAt([root], root, {}).y, 0);
  });

  test('taking a block off leaves its branch loose where it is', () {
    final out = removeBlock([note('a', 0, 0), note('b', 300, 0, under: 'a')], 'a');
    expect(out.single.id, 'b');
    expect(out.single.plugged, isNull);
    expect(out.single.x, 300);
  });

  test('a wire never makes a loop', () {
    final blocks = [note('a', 0, 0), note('b', 300, 0, under: 'a')];
    expect(wireUnder(blocks, 'a', 'b'), same(blocks));
    expect(wireUnder(blocks, 'b', 'b'), same(blocks));
  });

  test('tidy centres two children on the root and keeps the root still', () {
    final blocks = [note('r', 10, 100), note('x', 500, 0, under: 'r'), note('y', 500, 900, under: 'r')];
    final out = arrangeTrees(blocks, {'r': 80, 'x': 80, 'y': 80});
    final byId = {for (final b in out) b.id: b};
    expect(byId['r']!.x, 10);
    expect(byId['r']!.y, 100);
    expect(byId['x']!.x, 10 + 220 + levelGap);
    // spans 80 + 20 + 80 = 180 centred on 140 → tops at 50 and 150.
    expect(byId['x']!.y, 50);
    expect(byId['y']!.y, 150);
  });

  test('the outline reads each root, then its branches in order', () {
    final blocks = [
      note('b2', 300, 200, under: 'r'),
      note('r', 0, 0),
      note('b1', 300, 0, under: 'r'),
      note('leaf', 600, 0, under: 'b1'),
      note('loose', 0, 900),
    ];
    expect(outlineOf(blocks).map((l) => '${l.depth}${l.block.id}'), ['0r', '1b1', '2leaf', '1b2', '0loose']);
  });

  test('moving a block carries its branch', () {
    final out = moveBranchBy([note('a', 0, 0), note('b', 300, 0, under: 'a'), note('c', 0, 500)], 'a', 10, 5);
    expect(out.map((b) => (b.x, b.y)), [(10.0, 5.0), (310.0, 5.0), (0.0, 500.0)]);
  });

  test('unknown block fields survive a save', () {
    final b = BoardBlock.fromJson({'id': 'a', 'x': 1, 'y': 2, 'width': 220, 'z': 3, 'note': 'hi', 'future': true});
    expect(b.toJson()['future'], true);
  });
}
