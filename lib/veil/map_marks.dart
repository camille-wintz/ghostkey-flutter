import 'dart:ui' show Color;

import '../ds/tokens.dart';
import '../server/dto/maps.dart';
import 'roster.dart';
import 'whereabouts.dart';

// What is drawn over a map's picture besides its names: where people stand,
// the ways they took over a range, the trip in view and the ends of the one
// being asked for. Built from state here; the painter only draws it.

/// A ring where people stand, one colour per person, and their names.
typedef MapRing = ({MapPoint at, List<Color> colors, String label});

/// A line in drawing space: a route's part, or a person's trail.
typedef MapStroke = ({List<MapPoint> line, Color color, bool dashed});

class MapMarks {
  const MapMarks({
    this.rings = const [],
    this.strokes = const [],
    this.joints = const [],
    this.start,
    this.end,
    this.pulseEnd = false,
  });
  final List<MapRing> rings;
  final List<MapStroke> strokes;

  /// Where one part of a trip hands over to the next.
  final List<MapPoint> joints;
  final MapPoint? start;
  final MapPoint? end;

  /// The end is a dot still being placed.
  final bool pulseEnd;

  static const none = MapMarks();
}

/// A character's colour, fixed across chapters by their place in the cast.
Color personColor(List<String> cast, String name) {
  final i = cast.indexOf(name);
  return Ds.track(i < 0 ? 0 : i);
}

String _names(List<String> names) =>
    names.length <= 2 ? names.join(', ') : '${names.take(2).join(', ')} +${names.length - 2}';

/// Who is where, as rings — and over a range, the ways they took.
MapMarks whereaboutsMarks(ChapterPositions positions, List<String> cast) => MapMarks(
  rings: [
    for (final g in positions.placed)
      (
        at: (g.place.x, g.place.y),
        colors: [for (final n in g.names) personColor(cast, n)],
        label: _names([for (final n in g.names) titleCase(n.split(' ').first)]),
      ),
  ],
  strokes: [
    for (final t in positions.trails)
      (line: [for (final p in t.places) (p.x, p.y)], color: personColor(cast, t.name), dashed: true),
  ],
);

/// A planned trip's route: each part as it is drawn, a jump dotted, a dot
/// where one part hands over to the next, and its two ends.
MapMarks tripMarks(MapTrip trip) {
  final parts = trip.result.fragments.where((f) => f.line.length >= 2).toList();
  if (parts.isEmpty) return MapMarks.none;
  return MapMarks(
    strokes: [for (final f in parts) (line: f.line, color: Ds.accent, dashed: f.jump)],
    joints: [for (final f in parts.skip(1)) f.line.first],
    start: trip.result.fromAt ?? parts.first.line.first,
    end: trip.result.toAt ?? parts.last.line.last,
  );
}

/// The two ends of the trip being asked for.
MapMarks draftMarks(({MapPoint? from, MapPoint? to}) dots, {required bool placingEnd}) =>
    MapMarks(start: dots.from, end: dots.to, pulseEnd: placingEnd);
