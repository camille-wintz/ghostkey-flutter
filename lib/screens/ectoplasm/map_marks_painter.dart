import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_ink.dart';
import '../../ectoplasm/map_marks.dart';
import '../../server/dto/maps.dart';

/// What stands on a map, over its names: people's faces, the dots of a trip,
/// its pin, the chapters spent at a place. Sizes are screen pixels, whatever
/// the scale.
class MapMarksPainter extends CustomPainter {
  const MapMarksPainter({required this.marks, required this.drawingWidth});
  final MapMarks marks;
  final double drawingWidth;

  static const _face = MapMarks.face;
  static const _lone = MapMarks.loneFace;

  /// Faces shown over one place before the rest is a count.
  static const _shown = 4;

  Color get _casing => marks.night ? Ds.panel : MapInk.paper;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / drawingWidth;
    Offset at(MapPoint p) => Offset(p.$1 * scale, p.$2 * scale);
    for (final d in marks.dots) {
      _disc(canvas, at(d.at), d.size, d.color, border: 3, glow: d.glow);
    }
    if (marks.pin case final pin?) _pin(canvas, at(pin));
    for (final c in marks.crowds) {
      _crowd(canvas, at(c.at), c.faces, size.width);
    }
    final crowded = {for (final c in marks.crowds) c.at};
    for (final p in marks.pills) {
      _pill(canvas, at(p.at) - Offset(0, crowded.contains(p.at) ? _lone + 22 : 22), p.text, p.color, size.width);
    }
  }

  void _disc(Canvas canvas, Offset c, double size, Color color, {required double border, required bool glow}) {
    if (glow) {
      canvas.drawCircle(
        c,
        size / 2 + 3,
        Paint()
          ..color = color.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    canvas.drawCircle(c, size / 2, Paint()..color = _casing);
    canvas.drawCircle(c, size / 2 - border, Paint()..color = color);
  }

  /// Faces in a row over a place, each over the one before.
  void _crowd(Canvas canvas, Offset c, List<MapFace> faces, double width) {
    final size = faces.length == 1 ? _lone : _face;
    final rest = faces.length > _shown ? faces.length - _shown + 1 : 0;
    final row = [...rest > 0 ? faces.take(_shown - 1) : faces, if (rest > 0) (letter: '+$rest', color: Ds.mid)];
    const step = MapMarks.faceStep;
    final span = size + step * (row.length - 1);
    // Kept on the map: a place at its edge leans its row inward.
    final left = (c.dx - span / 2).clamp(8.0, width - span - 8);
    for (final (i, face) in row.indexed) {
      final at = Offset(left + size / 2 + i * step, c.dy - size / 2 - 8);
      _disc(canvas, at, size, face.color, border: 2, glow: true);
      _words(canvas, at, face.letter, DsStyle.ui(const DsStep(14, 17), color: Ds.panel, weight: FontWeight.w700));
    }
  }

  void _pill(Canvas canvas, Offset c, String text, Color color, double width) {
    final words = _laid(text, DsStyle.ui(const DsStep(13, 18), color: Ds.panel, weight: FontWeight.w600), 160);
    final x = c.dx.clamp(words.width / 2 + 18, width - words.width / 2 - 18);
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, c.dy), width: words.width + 20, height: 24),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      box,
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(box, Paint()..color = color);
    words.paint(canvas, Offset(x - words.width / 2, c.dy - words.height / 2));
  }

  /// A map pin with its point on [tip].
  void _pin(Canvas canvas, Offset tip) {
    const r = 8.75;
    final head = tip - const Offset(0, 17.5);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..cubicTo(tip.dx, tip.dy, tip.dx + r, tip.dy - 9, tip.dx + r, head.dy)
      ..arcToPoint(Offset(tip.dx - r, head.dy), radius: const Radius.circular(r), clockwise: false)
      ..cubicTo(tip.dx - r, tip.dy - 9, tip.dx, tip.dy, tip.dx, tip.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = MapInk.paper
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawPath(path, Paint()..color = MapInk.route);
    canvas.drawCircle(head, 3.2, Paint()..color = MapInk.paper);
  }

  TextPainter _laid(String text, TextStyle style, double room) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: room);

  void _words(Canvas canvas, Offset c, String text, TextStyle style) {
    final words = _laid(text, style, 40);
    words.paint(canvas, c - Offset(words.width / 2, words.height / 2));
  }

  @override
  bool shouldRepaint(MapMarksPainter old) => old.marks != marks || old.drawingWidth != drawingWidth;
}
