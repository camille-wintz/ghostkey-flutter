import 'dart:math' as math;
import 'dart:ui';

import '../server/dto/corkboard.dart';
import 'block_face.dart';
import 'board_math.dart';

// Where a board's wires run: which side each leaves by, and the mark it meets
// — a note's dot, an idea's bar. The desk's `lib/corkboard/sides.ts` and the
// ports in `lib/board/geometry.ts`; change them there and here together.

/// One wire, ready to draw, in world units.
typedef BoardWire = ({Offset from, Offset to, Slot side, Color color});

/// Clear ground enough for a wire to bend in.
const _clear = 24.0;

/// Which side of [parent] the wire to [child] leaves by. A block standing
/// clear to one side is wired from that side whatever its height: centre to
/// centre, a tall column of notes reads as "over" and "under", and the wire
/// would run up behind the notes between.
Slot wireSide(Rect parent, Rect child) {
  if (child.left >= parent.right + _clear) return Slot.right;
  if (child.right <= parent.left - _clear) return Slot.left;
  final d = child.center - parent.center;
  final across = d.dx.abs() / math.max(1, (parent.width + child.width) / 2);
  final down = d.dy.abs() / math.max(1, (parent.height + child.height) / 2);
  if (across > down) return d.dx >= 0 ? Slot.right : Slot.left;
  return d.dy >= 0 ? Slot.bottom : Slot.top;
}

Slot _facing(Slot side) => Slot.values[(side.index + 2) % 4];

/// How far down a block its sides are met: an idea's at its bar, anything
/// else at the middle.
double sideY(BlockFace face, WordsRole role, double height) => face.kind == FaceKind.words && role != WordsRole.note
    ? height - BlockLook.barBottom - BlockLook.bar / 2
    : height / 2;

/// A note's dot, within its block.
Offset noteDot(BlockFace face) => Offset(BlockLook.dotX, BlockLook.dotY(labelled: face.label.isNotEmpty));

List<BoardWire> wiresOf(List<BoardBlock> blocks, Map<String, BlockFace> faces, Heights heights) {
  final branches = branchCounts(blocks);
  final byId = {for (final b in blocks) b.id: b};
  const blank = BlockFace(title: '', body: '');

  Rect rectOf(BoardBlock b) => Rect.fromLTWH(b.x, b.y, b.width, heights[b.id] ?? 80);
  Offset edge(Rect r, Slot side, double y) => switch (side) {
    Slot.bottom => r.bottomCenter,
    Slot.right => Offset(r.right, r.top + y),
    Slot.top => r.topCenter,
    Slot.left => Offset(r.left, r.top + y),
  };

  final out = <BoardWire>[];
  for (final child in blocks) {
    final parent = byId[child.plugged?.into];
    if (parent == null) continue;
    final from = rectOf(parent), to = rectOf(child);
    final side = wireSide(from, to);
    final parentFace = faces[parent.id] ?? blank, face = faces[child.id] ?? blank;
    final parentRole = roleOf(parent, parentFace, branches[parent.id] ?? 0);
    final role = roleOf(child, face, branches[child.id] ?? 0);

    final Offset lands;
    if (face.kind == FaceKind.words && role == WordsRole.note) {
      final dot = Rect.fromCircle(center: to.topLeft + noteDot(face), radius: BlockLook.dotRadius);
      lands = edge(dot, _facing(side), dot.height / 2);
    } else {
      lands = edge(to, _facing(side), sideY(face, role, to.height));
    }
    out.add((
      from: edge(from, side, sideY(parentFace, parentRole, from.height)),
      to: lands,
      side: side,
      color: markColor(child),
    ));
  }
  return out;
}
