import 'dart:math' as math;
import 'dart:ui' show Rect;

import '../server/dto/maps.dart';
import '../veil/roster.dart' show smallWords;

// Where a drawn map's names go, over its picture — the desk's
// `render/layout.ts` (the area and line names) and `MapLettering.tsx` (the
// placing), ported number for number so a name sits where it does on the
// desk. Pure: the painter in screens/ectoplasm draws what this decides.

/// In screen pixels, whatever size the map is shown at; turned into drawing
/// units by the `unit` the caller measured.
const _placePx = {'capital': 20.0, 'city': 17.0, 'town': 15.5, 'port': 15.5, 'fort': 15.0, 'village': 14.0};
const _labelPx = {'sea': 22.0, 'region': 19.0, 'island': 15.5};
const _areaPx = 15.5;
const _linePx = 15.5;
const _placePriority = {'capital': 0, 'city': 1, 'port': 2, 'town': 3, 'fort': 4, 'village': 5, 'landmark': 6};

/// The smallest scale names still grow for: shown smaller than this, the map
/// would be all lettering.
const _minUnit = 0.5;

/// Something drawn over the map at a point: its box about it, in screen pixels.
typedef MapStanding = ({MapPoint at, Rect box});

enum LabelAnchor { start, middle, end }

/// One name set at a point; `y` is its baseline, as in SVG.
class PlacedName {
  const PlacedName({
    required this.text,
    required this.x,
    required this.y,
    required this.anchor,
    required this.fontSize,
    this.bold = false,
    this.italic = false,
  });
  final String text;
  final double x;
  final double y;
  final LabelAnchor anchor;
  final double fontSize;
  final bool bold;
  final bool italic;
}

/// A name set along a line (a river, a range, a street), on a path that reads
/// left to right, centred on it and lifted [lift] off it.
class LineName {
  const LineName({required this.text, required this.path, required this.fontSize, required this.lift});
  final String text;
  final List<MapPoint> path;
  final double fontSize;
  final double lift;
}

class MapNames {
  const MapNames({required this.points, required this.lines, required this.unit});
  final List<PlacedName> points;
  final List<LineName> lines;

  /// Screen pixels to one drawing unit, snapped.
  final double unit;
}

/// Steps of a twentieth, so a resize is not a new layout on every pixel.
double snapUnit(double unit, [double least = _minUnit]) => math.max(least, (unit * 20).round() / 20);

/// A place name as the map letters it: each word opens with a capital, the
/// joining words stay small. Only first letters are raised.
String placeNameCase(String name) {
  var first = true;
  return name.replaceAllMapped(RegExp(r'[^\s-]+'), (m) {
    final word = m[0]!;
    final opens = first;
    first = false;
    if (!opens && smallWords.contains(word.toLowerCase())) return word.toLowerCase();
    return word[0].toUpperCase() + word.substring(1);
  });
}

class _Rect {
  const _Rect(this.x0, this.y0, this.x1, this.y1);
  final double x0, y0, x1, y1;

  double overlap(_Rect b) {
    final dx = math.min(x1, b.x1) - math.max(x0, b.x0);
    if (dx <= 0) return 0;
    final dy = math.min(y1, b.y1) - math.max(y0, b.y0);
    return dy > 0 ? dx * dy : 0;
  }
}

_Rect _textBox(String text, double x, double y, LabelAnchor anchor, double fontSize) {
  final w = math.max(20, text.length * fontSize * 0.56) + 8;
  final h = fontSize * 1.18 + 4;
  final x0 = switch (anchor) {
    LabelAnchor.start => x - 3,
    LabelAnchor.end => x - w + 3,
    LabelAnchor.middle => x - w / 2,
  };
  final y0 = y - fontSize * 0.85 - 2;
  return _Rect(x0, y0, x0 + w, y0 + h);
}

double _score(_Rect box, List<_Rect> occupied, double width, double height) {
  var score = 0.0;
  for (final r in occupied) {
    score += box.overlap(r);
  }
  const pad = 10.0;
  if (box.x0 < pad) score += (pad - box.x0) * 50;
  if (box.x1 > width - pad) score += (box.x1 - (width - pad)) * 50;
  if (box.y0 < pad) score += (pad - box.y0) * 50;
  if (box.y1 > height - pad) score += (box.y1 - (height - pad)) * 50;
  return score;
}

({double x0, double y0, double x1, double y1}) _bounds(List<MapPoint> points) {
  var (x0, y0, x1, y1) = (double.infinity, double.infinity, -double.infinity, -double.infinity);
  for (final (x, y) in points) {
    x0 = math.min(x0, x);
    y0 = math.min(y0, y);
    x1 = math.max(x1, x);
    y1 = math.max(y1, y);
  }
  return (x0: x0, y0: y0, x1: x1, y1: y1);
}

/// Every name on [drawing], placed for a map shown at [unit] screen pixels
/// to the drawing unit. Empty when the picture has its names painted in.
/// [least] is the smallest scale names still grow for: the phone's stage goes
/// under the desk's, so its names keep their size at a phone's width.
/// Names keep clear of what [standing] says is drawn over the picture, which
/// the desk has no need of at its size.
MapNames letterMap(MapDrawing drawing, double unit, {double least = _minUnit, List<MapStanding> standing = const []}) {
  final u = snapUnit(unit, least);
  if (!drawing.overlay) return MapNames(points: const [], lines: const [], unit: u);
  final width = drawing.width;
  final height = drawing.height;
  final occupied = [
    for (final p in drawing.places) _Rect(p.x - 9, p.y - 9, p.x + 9, p.y + 9),
    for (final (:at, :box) in standing)
      _Rect(at.$1 + box.left / unit, at.$2 + box.top / unit, at.$1 + box.right / unit, at.$2 + box.bottom / unit),
  ];
  // Past a mark that stands on the place itself.
  final past = 14 / unit;
  final out = <PlacedName>[];

  // Settlements first, by rank, each on the clearest side of its mark.
  final ordered = [...drawing.places]
    ..sort((a, b) {
      final rank = (_placePriority[a.kind] ?? 6).compareTo(_placePriority[b.kind] ?? 6);
      if (rank != 0) return rank;
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
  for (final place in ordered) {
    final fontSize = (_placePx[place.kind] ?? 14) / u;
    final preferLeft = place.x > width - 150;
    final candidates = [
      preferLeft ? (place.x - 10, place.y + 5, LabelAnchor.end, 0) : (place.x + 10, place.y + 5, LabelAnchor.start, 0),
      preferLeft ? (place.x + 10, place.y + 5, LabelAnchor.start, 1) : (place.x - 10, place.y + 5, LabelAnchor.end, 1),
      (place.x, place.y - 13, LabelAnchor.middle, 2),
      (place.x, place.y + fontSize + 9, LabelAnchor.middle, 3),
      (place.x + 10, place.y - 10, LabelAnchor.start, 4),
      (place.x - 10, place.y - 10, LabelAnchor.end, 5),
      (place.x + 10, place.y + fontSize + 8, LabelAnchor.start, 6),
      (place.x - 10, place.y + fontSize + 8, LabelAnchor.end, 7),
      if (standing.isNotEmpty) ...[
        (place.x + past, place.y + 5, LabelAnchor.start, 8),
        (place.x - past, place.y + 5, LabelAnchor.end, 9),
        (place.x, place.y + fontSize + past, LabelAnchor.middle, 10),
        (place.x, place.y - past, LabelAnchor.middle, 11),
        (place.x + past, place.y + fontSize + past, LabelAnchor.start, 12),
        (place.x - past, place.y + fontSize + past, LabelAnchor.end, 13),
      ],
    ];
    var best = candidates.first;
    var bestBox = _textBox(place.name, best.$1, best.$2, best.$3, fontSize);
    var bestScore = _score(bestBox, occupied, width, height) + best.$4;
    for (final c in candidates.skip(1)) {
      final box = _textBox(place.name, c.$1, c.$2, c.$3, fontSize);
      final s = _score(box, occupied, width, height) + c.$4;
      if (s < bestScore) {
        best = c;
        bestBox = box;
        bestScore = s;
      }
    }
    occupied.add(bestBox);
    out.add(
      PlacedName(
        text: placeNameCase(place.name),
        x: best.$1,
        y: best.$2,
        anchor: best.$3,
        fontSize: fontSize,
        bold: place.kind == 'capital',
      ),
    );
  }

  // Seas, regions, islands and named areas, nudged into clear space when
  // their centre collides with a settlement's name.
  const offsets = [
    (0.0, 0.0), (0.0, 26.0), (0.0, -26.0), (0.0, 48.0), (0.0, -48.0), (45.0, 0.0), //
    (-45.0, 0.0), (45.0, 26.0), (-45.0, 26.0), (0.0, 72.0), (0.0, -72.0),
  ];
  void centred(String text, double x, double y, double fontSize) {
    var (bx, by) = (x, y);
    var bestBox = _textBox(text, x, y, LabelAnchor.middle, fontSize);
    var bestScore = _score(bestBox, occupied, width, height);
    if (bestScore > 0) {
      for (final (i, (dx, dy)) in offsets.indexed.skip(1)) {
        final box = _textBox(text, x + dx, y + dy, LabelAnchor.middle, fontSize);
        final s = _score(box, occupied, width, height) + i * 0.5;
        if (s < bestScore) {
          (bx, by) = (x + dx, y + dy);
          bestBox = box;
          bestScore = s;
        }
      }
    }
    occupied.add(bestBox);
    out.add(PlacedName(text: text, x: bx, y: by, anchor: LabelAnchor.middle, fontSize: fontSize, italic: true));
  }

  for (final label in drawing.labels) {
    centred(placeNameCase(label.text), label.x, label.y, (_labelPx[label.kind] ?? 19) / u);
  }
  // A long range or wood read as several boxes under one name: lettered once.
  final areaNames = <String>{};
  for (final area in drawing.areas) {
    final name = area.name;
    if (name == null || name.isEmpty || !areaNames.add(name) || area.outline.isEmpty) continue;
    final b = _bounds(area.outline);
    // A lake's name sits under it; a wood's over its top edge, clear of the trees.
    centred(placeNameCase(name), (b.x0 + b.x1) / 2, area.kind == 'lake' ? b.y1 + 18 : b.y0 - 8, _areaPx / u);
  }

  // Rivers, ranges and streets, named along themselves — unless the stretch
  // is shorter than its name, which would cut it off mid-word.
  final lines = <LineName>[];
  final lineNames = <String>{};
  for (final line in drawing.lines) {
    final name = line.name;
    if (name == null || name.isEmpty || line.path.length < 2) continue;
    var length = 0.0;
    for (var i = 1; i < line.path.length; i++) {
      length += math.sqrt(
        math.pow(line.path[i].$1 - line.path[i - 1].$1, 2) + math.pow(line.path[i].$2 - line.path[i - 1].$2, 2),
      );
    }
    if (length < name.length * 9 + 20 || !lineNames.add(name)) continue;
    // Lettering reads left to right whichever way the line was traced.
    final path = line.path.last.$1 < line.path.first.$1 ? line.path.reversed.toList() : line.path;
    lines.add(LineName(text: placeNameCase(name), path: path, fontSize: _linePx / u, lift: 8 / u));
  }

  return MapNames(points: out, lines: lines, unit: u);
}
