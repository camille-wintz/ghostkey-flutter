import 'dart:ui';

import '../core/pacing_wave.dart';

const Size _box = Size(720, 220);
const double _pad = 18;

/// The pacing wave as SVG markup in print colours, for the PDF. The desk's
/// `waveSvgMarkup` (`wisp/tasks/analyses/wave.ts`).
String waveSvg(List<double> values) {
  final points = wavePoints(values, _box, pad: _pad);
  if (points.isEmpty) return '';
  final line = _curve(points);
  final base = _box.height - _pad;
  final area = points.length < 2
      ? ''
      : '$line L ${_n(points.last.dx)} ${_n(base)} L ${_n(points.first.dx)} ${_n(base)} Z';
  final marks = StringBuffer();
  for (final (i, p) in points.indexed) {
    marks
      ..write('<circle cx="${_n(p.dx)}" cy="${_n(p.dy)}" r="3.5" fill="#3a5fc8"/>')
      ..write(
        '<text x="${_n(p.dx)}" y="${_n(_box.height - 2)}" font-size="10" text-anchor="middle" fill="#888">${i + 1}</text>',
      );
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${_n(_box.width)} ${_n(_box.height + 12)}">'
      '<line x1="${_n(_pad)}" x2="${_n(_box.width - _pad)}" y1="${_n(base)}" y2="${_n(base)}" stroke="#ddd"/>'
      '<path d="$area" fill="#3a5fc8" fill-opacity="0.12"/>'
      '<path d="$line" fill="none" stroke="#3a5fc8" stroke-width="2.5" stroke-linecap="round"/>'
      '$marks</svg>';
}

String _n(double v) => v.toStringAsFixed(1);

String _curve(List<Offset> points) {
  final d = StringBuffer('M ${_n(points.first.dx)} ${_n(points.first.dy)}');
  for (final c in waveCurves(points)) {
    d.write(' C ${_n(c.c1.dx)} ${_n(c.c1.dy)}, ${_n(c.c2.dx)} ${_n(c.c2.dy)}, ${_n(c.to.dx)} ${_n(c.to.dy)}');
  }
  return d.toString();
}
