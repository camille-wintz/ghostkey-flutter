import 'package:flutter/rendering.dart';

import '../../ds/tokens.dart';
import '../../server/dto/corkboard.dart';

/// The board's wires: from the side a block hangs from to the facing side of
/// the block hanging there, as a soft curve. The wire into the picked block
/// is lit.
class WirePainter extends CustomPainter {
  WirePainter({required this.blocks, required this.heights, required this.origin, this.picked});
  final List<BoardBlock> blocks;
  final Map<String, double> heights;

  /// The world point at the scene's top-left.
  final Offset origin;
  final String? picked;

  @override
  void paint(Canvas canvas, Size size) {
    final byId = {for (final b in blocks) b.id: b};
    final idle = Paint()
      ..color = Ds.edgeHi
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final lit = Paint()
      ..color = Ds.accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (final child in blocks) {
      final plug = child.plugged;
      final parent = plug == null ? null : byId[plug.into];
      if (plug == null || parent == null) continue;
      final (from, to, horizontal) = _ends(parent, child, plug.slot);
      final path = Path()..moveTo(from.dx, from.dy);
      if (horizontal) {
        final mid = (from.dx + to.dx) / 2;
        path.cubicTo(mid, from.dy, mid, to.dy, to.dx, to.dy);
      } else {
        final mid = (from.dy + to.dy) / 2;
        path.cubicTo(from.dx, mid, to.dx, mid, to.dx, to.dy);
      }
      canvas.drawPath(path, child.id == picked || parent.id == picked ? lit : idle);
    }
  }

  (Offset, Offset, bool) _ends(BoardBlock parent, BoardBlock child, Slot slot) {
    final ph = heights[parent.id] ?? 80, ch = heights[child.id] ?? 80;
    Offset at(double x, double y) => Offset(x, y) - origin;
    return switch (slot) {
      Slot.right => (at(parent.x + parent.width, parent.y + ph / 2), at(child.x, child.y + ch / 2), true),
      Slot.left => (at(parent.x, parent.y + ph / 2), at(child.x + child.width, child.y + ch / 2), true),
      Slot.bottom => (at(parent.x + parent.width / 2, parent.y + ph), at(child.x + child.width / 2, child.y), false),
      Slot.top => (at(parent.x + parent.width / 2, parent.y), at(child.x + child.width / 2, child.y + ch), false),
    };
  }

  @override
  bool shouldRepaint(WirePainter old) =>
      !identical(old.blocks, blocks) ||
      old.picked != picked ||
      old.origin != origin ||
      !identical(old.heights, heights);
}
