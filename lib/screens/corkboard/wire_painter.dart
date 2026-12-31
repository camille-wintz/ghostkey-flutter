import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../corkboard/wires.dart';
import '../../server/dto/corkboard.dart';

/// The board's wires: a thin line between two marks, in the colour of the
/// block it leads to, quiet enough that the words lead. The desk's
/// `paintQuietWire`.
class WirePainter extends CustomPainter {
  WirePainter({required this.wires, required this.origin});
  final List<BoardWire> wires;

  /// The world point at the scene's top-left.
  final Offset origin;

  /// The clear ground left between a mark and its wire.
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (final wire in wires) {
      final d = switch (wire.side) {
        Slot.bottom => const Offset(0, 1),
        Slot.right => const Offset(1, 0),
        Slot.top => const Offset(0, -1),
        Slot.left => const Offset(-1, 0),
      };
      final a = wire.from - origin + d * _gap;
      final b = wire.to - origin - d * _gap;
      // Along the gap it crosses, so a short one bends once instead of
      // doubling back.
      final across = ((b - a).dx * d.dx + (b - a).dy * d.dy).abs();
      final reach = d * math.min(120, math.max(16, across * 0.6));
      final c1 = a + reach, c2 = b - reach;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, b.dx, b.dy),
        Paint()
          ..color = wire.color.withValues(alpha: 0.5)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(WirePainter old) => !identical(old.wires, wires) || old.origin != origin;
}
