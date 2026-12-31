import 'dart:math' as math;
import 'dart:ui';

// The pacing curve's geometry, pure: one point per chapter, high for tension
// or action, low for a lull. The desk's `wisp/tasks/analyses/wave.ts`, so the
// two draw the same wave.

/// Intensities (0–10) placed left to right in a box, `pad` clear on every side.
List<Offset> wavePoints(List<double> values, Size box, {double pad = 12}) {
  final span = math.max(values.length - 1, 1);
  return [
    for (var i = 0; i < values.length; i++)
      Offset(
        values.length == 1 ? box.width / 2 : pad + (i / span) * (box.width - pad * 2),
        pad + (1 - values[i].clamp(0, 10) / 10) * (box.height - pad * 2),
      ),
  ];
}

/// A Catmull-Rom curve through the points as cubic Béziers — it passes through
/// every chapter's value, so a peak on the curve is a chapter.
Iterable<({Offset c1, Offset c2, Offset to})> waveCurves(List<Offset> points) sync* {
  for (var i = 0; i < points.length - 1; i++) {
    final p0 = i > 0 ? points[i - 1] : points[i];
    final p1 = points[i];
    final p2 = points[i + 1];
    final p3 = i + 2 < points.length ? points[i + 2] : p2;
    yield (c1: p1 + (p2 - p0) / 6, c2: p2 - (p3 - p1) / 6, to: p2);
  }
}

Path wavePath(List<Offset> points) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  for (final c in waveCurves(points)) {
    path.cubicTo(c.c1.dx, c.c1.dy, c.c2.dx, c.c2.dy, c.to.dx, c.to.dy);
  }
  return path;
}

/// The same curve closed down to `baseline`, for the filled wave.
Path waveArea(List<Offset> points, double baseline) {
  if (points.length < 2) return Path();
  return wavePath(points)
    ..lineTo(points.last.dx, baseline)
    ..lineTo(points.first.dx, baseline)
    ..close();
}
