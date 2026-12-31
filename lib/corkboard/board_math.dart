import 'dart:math' as math;

import '../server/dto/corkboard.dart';

// A board's edits as pure functions over a block list — the desk's
// `lib/board/geometry.ts`, `lib/board/arrange.ts` and `lib/corkboard/blocks.ts`
// said in Dart, so a board grown on the phone is shaped the way one grown on
// the desk is. Change the numbers there and here together.

/// How far a level stands from the one before it (the desk's LEVEL_GAP).
const levelGap = 72.0;

/// How far two blocks of one column stand apart (the desk's SIBLING_GAP).
const siblingGap = 20.0;

/// A note starts as wide as a short text (the desk's NOTE_WIDTH).
const noteWidth = 220.0;

/// A picture starts this wide (the desk's DEFAULT_WIDTH.image).
const pictureWidth = 260.0;

/// The server's cap on a note's words.
const noteMax = 2000;

typedef Heights = Map<String, double>;

double _heightOf(Heights heights, BoardBlock b) => heights[b.id] ?? 80;

int _topZ(List<BoardBlock> blocks) => blocks.fold(0, (m, b) => math.max(m, b.z));

/// A new, empty note at a point, on top — wired to a block when [plugged]
/// names one, wearing [tint].
List<BoardBlock> withNote(List<BoardBlock> blocks, String id, double x, double y, {Plug? plugged, int? tint}) => [
  ...blocks,
  BoardBlock(
    id: id,
    note: '',
    x: x.roundToDouble(),
    y: y.roundToDouble(),
    width: noteWidth,
    z: _topZ(blocks) + 1,
    plugged: plugged,
    tint: tint,
  ),
];

/// A library item pinned at a point, on top.
List<BoardBlock> withPlacement(
  List<BoardBlock> blocks,
  String id,
  String itemId,
  double x,
  double y, {
  double width = pictureWidth,
}) => [
  ...blocks,
  BoardBlock(id: id, itemId: itemId, x: x.roundToDouble(), y: y.roundToDouble(), width: width, z: _topZ(blocks) + 1),
];

List<BoardBlock> withNoteWords(List<BoardBlock> blocks, String id, String words) => [
  for (final b in blocks)
    b.id == id && b.isNote ? b.copyWith(note: words.length > noteMax ? words.substring(0, noteMax) : words) : b,
];

/// Where a new idea grown from [parent] lands: to its right, under the
/// branches it already has — where the tidy would put it. The desk's
/// `useBranching.growFrom`.
({double x, double y}) grownAt(List<BoardBlock> blocks, BoardBlock parent, Heights heights) {
  final kids = blocks.where((b) => b.plugged?.into == parent.id);
  final y = kids.isEmpty ? parent.y : kids.map((k) => k.y + _heightOf(heights, k)).reduce(math.max) + siblingGap;
  return (x: parent.x + parent.width + levelGap, y: y);
}

/// The block and everything hanging off it, to any depth.
Set<String> subtreeIds(List<BoardBlock> blocks, String rootId) {
  final ids = {rootId};
  var grew = true;
  while (grew) {
    grew = false;
    for (final b in blocks) {
      final into = b.plugged?.into;
      if (into != null && ids.contains(into) && !ids.contains(b.id)) {
        ids.add(b.id);
        grew = true;
      }
    }
  }
  return ids;
}

/// Move a block and its branch by a distance.
List<BoardBlock> moveBranchBy(List<BoardBlock> blocks, String id, double dx, double dy) {
  final ids = subtreeIds(blocks, id);
  return [for (final b in blocks) ids.contains(b.id) ? b.copyWith(x: b.x + dx, y: b.y + dy) : b];
}

/// Take a block off. Whatever was wired to it stays where it is, loose: the
/// board never throws away something the author didn't point at (the desk's
/// `removeBlock` with the fan rule).
List<BoardBlock> removeBlock(List<BoardBlock> blocks, String id) => [
  for (final b in blocks)
    if (b.id != id) b.plugged?.into == id ? b.copyWith(unplug: true) : b,
];

/// Wire [childId] under [parentId], unless that would make a loop.
List<BoardBlock> wireUnder(List<BoardBlock> blocks, String childId, String parentId) {
  if (childId == parentId || subtreeIds(blocks, childId).contains(parentId)) return blocks;
  return [for (final b in blocks) b.id == childId ? b.copyWith(plugged: Plug(parentId, Slot.right)) : b];
}

/// How many blocks branch from each block.
Map<String, int> branchCounts(List<BoardBlock> blocks) {
  final out = <String, int>{};
  for (final b in blocks) {
    final into = b.plugged?.into;
    if (into != null) out[into] = (out[into] ?? 0) + 1;
  }
  return out;
}

Map<String, List<BoardBlock>> _children(List<BoardBlock> blocks) {
  final ids = {for (final b in blocks) b.id};
  final out = <String, List<BoardBlock>>{};
  for (final b in blocks) {
    final into = b.plugged?.into;
    if (into != null && ids.contains(into)) (out[into] ??= []).add(b);
  }
  for (final list in out.values) {
    list.sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
  }
  return out;
}

/// The board's trees, tidied — the desk's `arrangeTrees`. Each root stays
/// where the author put it; each level opens to the right of the one before,
/// a group centred on the block it hangs from. A loose block holding nothing
/// is left alone.
List<BoardBlock> arrangeTrees(List<BoardBlock> blocks, Heights heights) {
  final ids = {for (final b in blocks) b.id};
  final children = _children(blocks);
  final spans = <String, double>{};

  double span(BoardBlock b, Set<String> seen) {
    final known = spans[b.id];
    if (known != null) return known;
    seen.add(b.id);
    final kids = (children[b.id] ?? const []).where((c) => !seen.contains(c.id)).toList();
    var stacked = 0.0;
    for (final (i, c) in kids.indexed) {
      stacked += span(c, seen) + (i > 0 ? siblingGap : 0);
    }
    return spans[b.id] = math.max(_heightOf(heights, b), stacked);
  }

  final placed = <String, ({double x, double y})>{};
  void lay(BoardBlock b, double x, double centreY, Set<String> seen) {
    seen.add(b.id);
    final kids = (children[b.id] ?? const []).where((c) => !seen.contains(c.id)).toList();
    if (kids.isEmpty) return;
    var total = 0.0;
    for (final (i, c) in kids.indexed) {
      total += span(c, {...seen}) + (i > 0 ? siblingGap : 0);
    }
    final childX = x + b.width + levelGap;
    var top = centreY - total / 2;
    for (final c in kids) {
      final s = span(c, {...seen});
      final centre = top + s / 2;
      placed[c.id] = (x: childX.roundToDouble(), y: (centre - _heightOf(heights, c) / 2).roundToDouble());
      lay(c, childX, centre, seen);
      top += s + siblingGap;
    }
  }

  for (final root in blocks) {
    final into = root.plugged?.into;
    if (into != null && ids.contains(into)) continue;
    if (!children.containsKey(root.id)) continue;
    lay(root, root.x, root.y + _heightOf(heights, root) / 2, {});
  }

  return [
    for (final b in blocks)
      if (placed[b.id] case final at? when at.x != b.x || at.y != b.y) b.copyWith(x: at.x, y: at.y) else b,
  ];
}

/// One line of the board read as an outline: a block and how deep it sits.
typedef OutlineLine = ({BoardBlock block, int depth});

/// The board read top to bottom: each root in the order it sits on the
/// board, each branch under the idea it grows from, in reading order. Loose
/// blocks are roots of their own.
List<OutlineLine> outlineOf(List<BoardBlock> blocks) {
  final ids = {for (final b in blocks) b.id};
  final children = _children(blocks);
  final roots = blocks.where((b) => b.plugged == null || !ids.contains(b.plugged!.into)).toList()
    ..sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
  final out = <OutlineLine>[];
  final seen = <String>{};
  void walk(BoardBlock b, int depth) {
    if (!seen.add(b.id)) return;
    out.add((block: b, depth: depth));
    for (final c in children[b.id] ?? const <BoardBlock>[]) {
      walk(c, depth + 1);
    }
  }

  for (final r in roots) {
    walk(r, 0);
  }
  return out;
}

/// The point a camera first looks at: the top-left of everything.
({double x, double y, double right, double bottom}) boundsOf(List<BoardBlock> blocks, Heights heights) {
  if (blocks.isEmpty) return (x: 0, y: 0, right: 0, bottom: 0);
  var x = double.infinity, y = double.infinity, r = -double.infinity, btm = -double.infinity;
  for (final b in blocks) {
    x = math.min(x, b.x);
    y = math.min(y, b.y);
    r = math.max(r, b.x + b.width);
    btm = math.max(btm, b.y + _heightOf(heights, b));
  }
  return (x: x, y: y, right: r, bottom: btm);
}
