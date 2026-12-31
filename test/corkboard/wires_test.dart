import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/corkboard/block_face.dart';
import 'package:ghostkey/corkboard/wires.dart';
import 'package:ghostkey/server/dto/corkboard.dart';

BoardBlock note(String id, double x, double y, {String? under, String? words}) => BoardBlock(
  id: id,
  note: words ?? id,
  x: x,
  y: y,
  width: 220,
  z: 0,
  plugged: under == null ? null : Plug(under, Slot.right),
);

ResearchRun runWith(String site) => ResearchRun.fromJson({
  'id': 'run',
  'prompt': 'p',
  'sources': [
    {'id': 's', 'url': 'https://themobmuseum.org/a', 'title': 't', 'site': site, 'host': 'themobmuseum.org'},
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a block clear to one side is wired from that side, however far down it is', () {
    const parent = Rect.fromLTWH(0, 0, 220, 80);
    expect(wireSide(parent, const Rect.fromLTWH(292, 2000, 220, 40)), Slot.right);
    expect(wireSide(parent, const Rect.fromLTWH(-292, -2000, 220, 40)), Slot.left);
    expect(wireSide(parent, const Rect.fromLTWH(20, 300, 220, 40)), Slot.bottom);
    expect(wireSide(parent, const Rect.fromLTWH(20, -300, 220, 40)), Slot.top);
  });

  test('a wire runs from the idea\'s bar to the note\'s dot', () {
    final blocks = [note('r', 0, 0), note('k', 292, 100, under: 'r')];
    final faces = {for (final b in blocks) b.id: faceOf(b, const {})};
    final wire = wiresOf(blocks, faces, {'r': 80, 'k': 42}).single;
    expect(wire.from, const Offset(220, 80 - 9 - 8));
    expect(wire.to, const Offset(292 + 1, 100 + 8 + 13));
  });

  test('words are a note until something branches from them', () {
    final root = note('r', 0, 0), kid = note('k', 0, 0, under: 'r');
    final face = faceOf(root, const {});
    expect(roleOf(root, face, 0), WordsRole.note);
    expect(roleOf(root, face, 2), WordsRole.root);
    expect(roleOf(kid, face, 1), WordsRole.idea);
  });

  test('a one-line note and a one-line root stand as tall as on the desk', () {
    final heights = heightsOf([note('r', 0, 0), note('k', 292, 0, under: 'r')], const {});
    expect(heights['k'], 42);
    expect(heights['r'], 6 + 32 + 42);
  });

  test('only a source the research has is lifted out of the words', () {
    final b = note('n', 0, 0, words: 'Bootleggers used coffins (Mob Museum)');
    final sourced = faceOf(b, const {}, run: runWith('Mob Museum'));
    expect(sourced.label, 'Mob Museum');
    expect(sourced.words, 'Bootleggers used coffins');
    final own = faceOf(b, const {});
    expect(own.label, '');
    expect(own.words, 'Bootleggers used coffins (Mob Museum)');
  });
}
