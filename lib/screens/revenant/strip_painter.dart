import 'package:flutter/material.dart';

import '../../timelines/timeline_strip.dart';
import '../../ui/strip_night.dart';

/// A timeline drawn small, in its own colour on a night of the same colour:
/// its eras as bands, its events on a line, a moon behind the turning point.
class StripPainter extends CustomPainter {
  const StripPainter({required this.strip, required this.hue});
  final TimelineStrip strip;
  final Color hue;

  /// An undated event's ring.
  static const double ring = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    double x(double across) => across * size.width;
    paintStripNight(canvas, size, hue, Offset(x(strip.moon), y));

    final band = Paint()..color = stripTint(hue, 0.48);
    for (final era in strip.eras) {
      canvas.drawRRect(RRect.fromLTRBR(x(era.from) - 9, y - 9, x(era.to) + 9, y + 9, const Radius.circular(9)), band);
    }

    canvas.drawRect(Rect.fromLTRB(x(strip.from), y - 1, x(strip.to), y + 1), Paint()..color = hue);

    final rim = Paint()
      ..color = hue
      ..style = PaintingStyle.stroke
      ..strokeWidth = ring;
    for (final point in strip.points) {
      final at = Offset(x(point.x), y);
      final radius = point.big ? 10.0 : 6.0;
      canvas.drawCircle(at, radius, Paint()..color = point.open ? stripGround(hue) : hue);
      if (point.open) canvas.drawCircle(at, radius - ring / 2, rim);
    }
  }

  @override
  bool shouldRepaint(StripPainter old) => old.strip != strip || old.hue != hue;
}
