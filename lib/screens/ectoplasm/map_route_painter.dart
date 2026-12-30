import 'package:flutter/material.dart';

import '../../ectoplasm/map_ink.dart';
import '../../ectoplasm/map_marks.dart';
import '../../server/dto/maps.dart';

/// What lies on the ground of a map, under its names: the lines of a trip or
/// of one person's way, and the ring round a tapped place. Drawing space
/// scaled to the size shown; the lines' own widths are screen pixels.
class MapRoutePainter extends CustomPainter {
  const MapRoutePainter({required this.marks, required this.drawingWidth});
  final MapMarks marks;
  final double drawingWidth;

  Color get _casing => marks.night ? MapInk.night.withValues(alpha: 0.7) : MapInk.paper;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / drawingWidth;
    Offset at(MapPoint p) => Offset(p.$1 * scale, p.$2 * scale);
    for (final s in marks.strokes) {
      if (s.line.length < 2) continue;
      _stroke(canvas, _path([for (final p in s.line) at(p)]), s.color, s.dotted);
    }
    if (marks.ring case final ring?) {
      final box = Rect.fromCenter(center: at(ring), width: size.width * 0.3, height: size.width * 0.2);
      canvas.drawOval(box, _pen(_casing, 8));
      canvas.drawOval(box, _pen(MapInk.route, 3.6));
    }
  }

  Paint _pen(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  void _stroke(Canvas canvas, Path path, Color color, bool dotted) {
    if (marks.night) {
      canvas.drawPath(
        path,
        _pen(color.withValues(alpha: 0.5), 6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    final drawn = dotted ? _dots(path) : path;
    canvas.drawPath(drawn, _pen(_casing, dotted ? 7.2 : 6.2));
    canvas.drawPath(drawn, _pen(color, dotted ? 4.3 : 3));
  }

  /// Round dots: dashes too short to see, capped round.
  Path _dots(Path source) {
    const step = 8.5;
    final out = Path();
    for (final metric in source.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += step) {
        out.addPath(metric.extractPath(d, d + 0.5), Offset.zero);
      }
    }
    return out;
  }

  /// Through the points, each corner rounded off.
  Path _path(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = (pts[i] + pts[i + 1]) / 2;
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  @override
  bool shouldRepaint(MapRoutePainter old) => old.marks != marks || old.drawingWidth != drawingWidth;
}
