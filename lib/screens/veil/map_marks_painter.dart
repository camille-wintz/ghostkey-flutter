import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../veil/map_marks.dart';

/// Draws [MapMarks] over a map's picture, in drawing space scaled to the size
/// shown. Sizes are screen pixels, whatever the scale. Lit things glow in
/// their own colour; the picture underneath stays as it was painted.
class MapMarksPainter extends CustomPainter {
  const MapMarksPainter({required this.marks, required this.drawingWidth, required this.breath});
  final MapMarks marks;
  final double drawingWidth;

  /// 0–1, the slow breath of the lit marks.
  final double breath;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / drawingWidth;
    Offset at(MapPoint p) => Offset(p.$1 * scale, p.$2 * scale);

    for (final s in marks.strokes) {
      _stroke(canvas, [for (final p in s.line) at(p)], s.color, s.dashed);
    }
    for (final j in marks.joints) {
      canvas.drawCircle(at(j), 5, Paint()..color = const Color(0xFFFBF5E6));
      canvas.drawCircle(
        at(j),
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = _deep(Ds.accent),
      );
    }
    if (marks.start != null) _end(canvas, at(marks.start!), Ds.accent, pulse: false);
    if (marks.end != null) _end(canvas, at(marks.end!), Ds.attention, pulse: marks.pulseEnd);
    for (final r in marks.rings) {
      _ring(canvas, at(r.at), r.colors);
    }
    for (final r in marks.rings) {
      _chip(canvas, at(r.at), r.label, r.colors);
    }
  }

  Color _deep(Color c) => Color.lerp(c, const Color(0xFF0E1A3A), 0.55)!;

  Path _path(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  void _stroke(Canvas canvas, List<Offset> pts, Color color, bool dashed) {
    if (pts.length < 2) return;
    final path = _path(pts);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: 0.35 + 0.15 * breath)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _deep(color);
    canvas.drawPath(dashed ? _dashed(path, 7, 6) : path, ink);
  }

  Path _dashed(Path source, double on, double off) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += on + off) {
        out.addPath(metric.extractPath(d, (d + on).clamp(0, metric.length)), Offset.zero);
      }
    }
    return out;
  }

  void _end(Canvas canvas, Offset c, Color color, {required bool pulse}) {
    if (pulse) {
      canvas.drawCircle(
        c,
        14 + 4 * breath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.4 + 0.4 * breath),
      );
    }
    canvas.drawCircle(
      c,
      11,
      Paint()
        ..color = color.withValues(alpha: 0.45 + 0.2 * breath)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(c, 7, Paint()..color = color);
    canvas.drawCircle(
      c,
      7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Ds.void_,
    );
  }

  /// One ring per place; with several people, their colours sweep it in turn.
  void _ring(Canvas canvas, Offset c, List<Color> colors) {
    const radius = 11.0;
    final rect = Rect.fromCircle(center: c, radius: radius);
    final sweep = 2 * 3.141592653589793 / colors.length;
    for (var i = 0; i < colors.length; i++) {
      canvas.drawCircle(
        c,
        radius + 2,
        Paint()
          ..color = colors[i].withValues(alpha: (0.3 + 0.25 * breath) / colors.length)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawArc(
        rect,
        -3.141592653589793 / 2 + i * sweep,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = colors[i],
      );
    }
  }

  /// Who stands there, on a dark pill beside the ring.
  void _chip(Canvas canvas, Offset c, String label, List<Color> colors) {
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: DsStyle.ui(const DsStep(12, 16), color: Ds.hi, weight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 140);
    final dots = colors.length.clamp(1, 3) * 6.0 + 2;
    final width = 8 + dots + 4 + text.width + 10;
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(c.dx + 16, c.dy - 12, width, 24), const Radius.circular(12));
    canvas.drawRRect(box, Paint()..color = const Color(0xC7090B0E));
    for (var i = 0; i < colors.length.clamp(1, 3); i++) {
      final dot = Offset(box.left + 12 + i * 6, c.dy);
      canvas.drawCircle(dot, 4, Paint()..color = colors[i]);
    }
    text.paint(canvas, Offset(box.left + 8 + dots + 4, c.dy - text.height / 2));
  }

  @override
  bool shouldRepaint(MapMarksPainter old) =>
      old.marks != marks || old.breath != breath || old.drawingWidth != drawingWidth;
}
