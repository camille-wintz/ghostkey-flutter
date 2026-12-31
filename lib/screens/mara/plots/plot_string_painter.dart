import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../mara/plot_shape.dart';
import '../../../ui/strip_night.dart';

/// A plot drawn small, in its own colour on a night of the same colour: a bead
/// a beat on the curve its structure takes, the moon behind the one it turns on.
class PlotStringPainter extends CustomPainter {
  const PlotStringPainter({required this.shape, required this.hue});
  final PlotShape shape;
  final Color hue;

  /// An open beat's ring.
  static const double ring = 1.5;

  static const double _inset = 19;
  static const double _low = 51;
  static const double _climb = 34;
  static const double _turnSize = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = shape.beats.isEmpty ? 0.0 : (size.width - 2 * _inset) / shape.length;
    final points = [for (final b in shape.beats) Offset(_inset + b.at * slot, _low - b.rise * _climb)];
    final middle = size.height / 2;
    paintStripNight(canvas, size, hue, points.isEmpty ? Offset(size.width / 2, middle) : points[shape.turn]);

    final string = Path();
    if (points.isEmpty) {
      // Nothing strung on it: the string alone.
      string
        ..moveTo(_inset, middle)
        ..lineTo(size.width - _inset, middle);
    } else {
      string.moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final (a, b) = (points[i - 1], points[i]);
        final half = (a.dx + b.dx) / 2;
        string.cubicTo(half, a.dy, half, b.dy, b.dx, b.dy);
      }
    }
    canvas.drawPath(
      string,
      Paint()
        ..color = hue.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    final bead = math.max(2.0, math.min(7.0, slot - 3));
    final rim = Paint()
      ..color = hue
      ..style = PaintingStyle.stroke
      ..strokeWidth = ring;
    for (final (i, at) in points.indexed) {
      final radius = (i == shape.turn ? _turnSize : bead) / 2;
      final open = shape.beats[i].open;
      canvas.drawCircle(at, radius, Paint()..color = open ? stripGround(hue) : hue);
      if (open && radius > ring / 2) canvas.drawCircle(at, radius - ring / 2, rim);
    }
  }

  @override
  bool shouldRepaint(PlotStringPainter old) => old.shape != shape || old.hue != hue;
}
