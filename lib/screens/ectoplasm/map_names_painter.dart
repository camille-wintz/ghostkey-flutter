import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ectoplasm/map_ink.dart';
import '../../ectoplasm/map_lettering.dart';

/// A drawn map's names, over its picture. Paints in drawing space (1000
/// across), scaled to the size shown; where each name goes is [letterMap]'s,
/// not this painter's. Dark ink on a paper halo by day; by night light on the
/// dark, except where a light shows the day through.
class MapNamesPainter extends CustomPainter {
  const MapNamesPainter({
    required this.names,
    required this.drawingWidth,
    this.modern = false,
    this.night = false,
    this.lights = const [],
    this.only,
  });
  final MapNames names;
  final double drawingWidth;
  final bool modern;
  final bool night;

  /// Where the day shows through, the radius in drawing units.
  final List<({MapPoint at, double radius})> lights;

  /// The one name to set, larger; null sets them all.
  final String? only;

  static const _onlyPx = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / drawingWidth);
    for (final name in names.points) {
      if (only == null || name.text == only) _point(canvas, name);
    }
    if (only == null) {
      for (final line in names.lines) {
        _along(canvas, line);
      }
    }
    canvas.restore();
  }

  /// In the solid part of a light, near enough to its middle to read as day.
  bool _lit(double x, double y) =>
      lights.any((l) => (Offset(x, y) - Offset(l.at.$1, l.at.$2)).distance < l.radius * 0.5);

  TextStyle _style(double fontSize, {required bool dark, bool small = false, bool italic = false}) {
    final paper = dark ? MapInk.night : (modern ? MapInk.white : MapInk.paper);
    final ink = dark ? (small || italic ? Ds.soft : Ds.hi) : (modern ? MapInk.print : MapInk.text);
    final u = names.unit;
    return DsStyle.prose(
      DsStep(fontSize, fontSize * 1.2),
      color: ink,
      weight: dark ? FontWeight.w500 : FontWeight.w600,
    ).copyWith(
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      // Soft paper round the letters, thick near them.
      shadows: [
        for (final blur in dark ? const [4.0, 4.0, 8.0] : const [3.0, 3.0, 3.0, 6.0, 9.0])
          Shadow(color: paper, blurRadius: blur / u),
      ],
    );
  }

  TextPainter _laid(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();

  void _point(Canvas canvas, PlacedName name) {
    final fontSize = only == null ? name.fontSize : _onlyPx / names.unit;
    TextPainter laid({required bool dark}) =>
        _laid(name.text, _style(fontSize, dark: dark, small: name.fontSize * names.unit < 15, italic: name.italic));
    var text = laid(dark: night);
    double left(TextPainter t) => switch (name.anchor) {
      LabelAnchor.start => name.x,
      LabelAnchor.middle => name.x - t.width / 2,
      LabelAnchor.end => name.x - t.width,
    };
    if (night && _lit(left(text) + text.width / 2, name.y - fontSize * 0.3)) text = laid(dark: false);
    text.paint(canvas, Offset(left(text), name.y - text.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  }

  /// A river's or a range's name, one letter at a time along its smoothed
  /// line, centred on it and lifted off it.
  void _along(Canvas canvas, LineName line) {
    final metric = _smooth(line.path).computeMetrics().firstOrNull;
    if (metric == null) return;
    final style = _style(line.fontSize, dark: night, italic: true);
    final letters = [for (final c in line.text.characters) _laid(c, style)];
    final width = letters.fold(0.0, (w, l) => w + l.width);
    if (width > metric.length) return;
    var along = (metric.length - width) / 2;
    for (final letter in letters) {
      final tangent = metric.getTangentForOffset(along + letter.width / 2);
      along += letter.width;
      if (tangent == null) continue;
      canvas.save();
      canvas.translate(tangent.position.dx, tangent.position.dy);
      canvas.rotate(-tangent.angle);
      letter.paint(
        canvas,
        Offset(-letter.width / 2, -line.lift - letter.computeDistanceToActualBaseline(TextBaseline.alphabetic)),
      );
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
      old.names != names ||
      old.drawingWidth != drawingWidth ||
      old.modern != modern ||
      old.night != night ||
      old.lights != lights ||
      old.only != only;
}
