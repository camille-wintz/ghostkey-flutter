import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../veil/map_lettering.dart';

/// The ink the desk letters a picture map with (`render/ink.ts`): a deep brown
/// over a paper halo, so a name reads on sea and forest alike — or near-black
/// over white on a present-day map.
const _parchment = (ink: Color(0xFF1F1409), halo: Color(0xFFFBF3DC));
const _white = (ink: Color(0xFF16181D), halo: Color(0xFFFFFFFF));

/// A drawn map's names, over its picture — what `MapLettering.tsx` draws on
/// the desk. Paints in drawing space (1000 across), scaled to the size shown;
/// where each name goes is [letterMap]'s, not this painter's.
class MapNamesPainter extends CustomPainter {
  const MapNamesPainter({required this.names, required this.drawingWidth, this.modern = false});
  final MapNames names;
  final double drawingWidth;
  final bool modern;

  ({Color ink, Color halo}) get _colours => modern ? _white : _parchment;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / drawingWidth);
    final halo = haloPx / names.unit;
    for (final name in names.points) {
      _point(canvas, name, halo);
    }
    for (final line in names.lines) {
      _along(canvas, line, halo);
    }
    canvas.restore();
  }

  TextStyle _style(double fontSize, {bool bold = false, bool italic = false}) => DsStyle.prose(
    DsStep(fontSize, fontSize * 1.2),
    weight: bold ? FontWeight.w700 : FontWeight.w600,
  ).copyWith(fontStyle: italic ? FontStyle.italic : FontStyle.normal);

  /// The same text twice: the halo stroked wide underneath, the ink on top.
  (TextPainter, TextPainter) _pair(String text, TextStyle style, double halo) {
    final under = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = halo
            ..strokeJoin = StrokeJoin.round
            ..color = _colours.halo,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final over = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: _colours.ink),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    return (under, over);
  }

  void _point(Canvas canvas, PlacedName name, double halo) {
    final (under, over) = _pair(name.text, _style(name.fontSize, bold: name.bold, italic: name.italic), halo);
    final baseline = over.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final x = switch (name.anchor) {
      LabelAnchor.start => name.x,
      LabelAnchor.middle => name.x - over.width / 2,
      LabelAnchor.end => name.x - over.width,
    };
    final at = Offset(x, name.y - baseline);
    under.paint(canvas, at);
    over.paint(canvas, at);
  }

  /// A river's or a range's name, one letter at a time along its smoothed
  /// line, centred on it and lifted off it.
  void _along(Canvas canvas, LineName line, double halo) {
    final metric = _smooth(line.path).computeMetrics().firstOrNull;
    if (metric == null) return;
    final style = _style(line.fontSize, italic: true);
    final letters = [for (final c in line.text.characters) _pair(c, style, halo)];
    final width = letters.fold(0.0, (w, l) => w + l.$2.width);
    if (width > metric.length) return;
    var along = (metric.length - width) / 2;
    for (final (under, over) in letters) {
      final mid = along + over.width / 2;
      final tangent = metric.getTangentForOffset(mid);
      along += over.width;
      if (tangent == null) continue;
      final baseline = over.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas.save();
      canvas.translate(tangent.position.dx, tangent.position.dy);
      canvas.rotate(-tangent.angle);
      final at = Offset(-over.width / 2, -line.lift - baseline);
      under.paint(canvas, at);
      over.paint(canvas, at);
      canvas.restore();
    }
  }

  /// A Catmull-Rom curve through the traced points, as the desk smooths its
  /// lines, so the lettering bends rather than kinks.
  ui.Path _smooth(List<MapPoint> points) {
    final path = ui.Path()..moveTo(points.first.$1, points.first.$2);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[math.max(0, i - 1)];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[math.min(points.length - 1, i + 2)];
      path.cubicTo(
        p1.$1 + (p2.$1 - p0.$1) / 6,
        p1.$2 + (p2.$2 - p0.$2) / 6,
        p2.$1 - (p3.$1 - p1.$1) / 6,
        p2.$2 - (p3.$2 - p1.$2) / 6,
        p2.$1,
        p2.$2,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(MapNamesPainter old) =>
      old.names != names || old.drawingWidth != drawingWidth || old.modern != modern;
}
