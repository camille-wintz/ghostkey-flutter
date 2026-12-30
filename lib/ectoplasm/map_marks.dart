import 'dart:ui' show Color, Offset, Rect;

import '../ds/tokens.dart';
import '../server/dto/maps.dart';
import 'map_ink.dart';
import 'map_lettering.dart' show MapStanding;
import 'stays.dart';
import 'trip_draft.dart';
import 'whereabouts.dart';

// What is drawn over a map's picture besides its names: who stands where, one
// person's way through a run of chapters, the trip in view, the ends of the
// one being asked for, the place that was tapped. Built from state here; the
// painters only draw it.

/// A person as the map shows them: an initial on their colour.
typedef MapFace = ({String letter, Color color});

/// People standing at one place, their faces over it.
typedef MapCrowd = ({MapPoint at, List<MapFace> faces});

/// A line in drawing space. A dotted one crosses no ground.
typedef MapStroke = ({List<MapPoint> line, Color color, bool dotted});

typedef MapDot = ({MapPoint at, Color color, double size, bool glow});

/// Words on a colour, over a place.
typedef MapPill = ({MapPoint at, String text, Color color});

/// Where the day shows through a darkened map, its radius in screen pixels.
typedef MapLight = ({MapPoint at, double radius});

class MapMarks {
  const MapMarks({
    this.night = false,
    this.lights = const [],
    this.strokes = const [],
    this.dots = const [],
    this.crowds = const [],
    this.pills = const [],
    this.pin,
    this.ring,
  });

  /// The picture is darkened, and only [lights] show it as it was painted.
  final bool night;
  final List<MapLight> lights;
  final List<MapStroke> strokes;
  final List<MapDot> dots;
  final List<MapCrowd> crowds;
  final List<MapPill> pills;

  /// Where a trip ends.
  final MapPoint? pin;

  /// The place that was tapped.
  final MapPoint? ring;

  /// A face alone over a place; how far one of several is on from the last.
  static const loneFace = 38.0;
  static const face = 34.0;
  static const faceStep = 27.0;

  /// The room all of it takes, for the names to keep out of.
  List<MapStanding> get standing => [
    for (final d in dots) (at: d.at, box: Rect.fromCircle(center: Offset.zero, radius: d.size / 2)),
    if (pin case final pin?) (at: pin, box: const Rect.fromLTRB(-11, -29, 11, 2)),
    for (final c in crowds)
      (
        at: c.at,
        box: Rect.fromCenter(
          center: const Offset(0, -26),
          width: loneFace + faceStep * (c.faces.length.clamp(1, 4) - 1),
          height: loneFace,
        ),
      ),
    for (final p in pills)
      (
        at: p.at,
        box: Rect.fromCenter(
          center: Offset(0, crowds.any((c) => c.at == p.at) ? -60 : -22),
          width: p.text.length * 7.0 + 20,
          height: 24,
        ),
      ),
  ];

  static const none = MapMarks();
  static const dark = MapMarks(night: true);
}

/// A character's colour, fixed across chapters by their place in the cast.
Color personColor(List<String> cast, String name) {
  final i = cast.indexOf(name);
  return Ds.track(i < 0 ? 0 : i);
}

String _first(String name, int letters) {
  final runes = name.trim().runes.take(letters).toList();
  if (runes.isEmpty) return '?';
  return String.fromCharCode(runes.first).toUpperCase() + String.fromCharCodes(runes.skip(1)).toLowerCase();
}

/// Each name's initial; two letters where another beside it shares it.
List<MapFace> facesOf(List<String> names, List<String> cast) {
  final ones = [for (final n in names) _first(n, 1)];
  return [
    for (final (i, n) in names.indexed)
      (letter: ones.where((o) => o == ones[i]).length > 1 ? _first(n, 2) : ones[i], color: personColor(cast, n)),
  ];
}

/// Who one chapter leaves where: the map dark but for the places they are at.
MapMarks crowdMarks(ChapterPositions positions, List<String> cast) => MapMarks(
  night: true,
  lights: [for (final (i, g) in positions.placed.indexed) (at: (g.place.x, g.place.y), radius: i == 0 ? 105 : 70)],
  crowds: [for (final g in positions.placed) (at: (g.place.x, g.place.y), faces: facesOf(g.names, cast))],
);

/// One person's way through a run of chapters: their face where it starts,
/// the chapters they spend at each place, and the line between. The line is a
/// trip's own where one already links the two places.
MapMarks stayMarks(List<Stay> stays, List<MapTrip> trips, {required String name, required List<String> cast}) {
  if (stays.isEmpty) return MapMarks.dark;
  final color = personColor(cast, name);
  final seen = <String>{};
  final spots = [
    for (final s in stays)
      if (seen.add(s.spot.id)) s.spot,
  ];
  return MapMarks(
    night: true,
    lights: [for (final (i, s) in spots.indexed) (at: (s.x, s.y), radius: i == 0 ? 95 : 48)],
    strokes: [
      for (var i = 1; i < stays.length; i++)
        () {
          final way = wayBetween(trips, stays[i - 1].spot, stays[i].spot);
          return (line: way.line, color: color, dotted: way.dotted);
        }(),
    ],
    dots: [for (final s in spots.skip(1)) (at: (s.x, s.y), color: color, size: 14, glow: true)],
    crowds: [
      (at: (spots.first.x, spots.first.y), faces: facesOf([name], cast)),
    ],
    pills: [
      for (final s in spots)
        if (chaptersAt(stays, s.id) case final words when words.isNotEmpty) (at: (s.x, s.y), text: words, color: color),
    ],
  );
}

/// A planned trip's route: each part as it is drawn, a jump dotted, a dot
/// where one part hands over to the next, a pin where it ends.
MapMarks tripMarks(MapTrip trip) {
  final parts = trip.result.fragments.where((f) => f.line.length >= 2).toList();
  if (parts.isEmpty) return MapMarks.none;
  final start = trip.result.fromAt ?? parts.first.line.first;
  return MapMarks(
    strokes: [for (final f in parts) (line: f.line, color: MapInk.route, dotted: f.jump)],
    dots: [
      (at: start, color: MapInk.route, size: 14, glow: false),
      for (final f in parts.skip(1)) (at: f.line.first, color: MapInk.route, size: 12, glow: false),
    ],
    pin: trip.result.toAt ?? parts.last.line.last,
  );
}

/// The trip being asked for. While an end is open every place is a dot to
/// tap, the start lit; once both are set, only the two ends.
MapMarks draftMarks(TripDraftState draft, List<MapPlace> places) {
  final (:from, :to) = draftDots(draft, places);
  final picking = draft.slot != TripSlot.how;
  return MapMarks(
    dots: [
      if (picking)
        for (final p in places)
          if ((p.x, p.y) != from && (p.x, p.y) != to) (at: (p.x, p.y), color: MapInk.route, size: 16, glow: false),
      if (from != null) (at: from, color: picking ? Ds.accent : MapInk.route, size: picking ? 20 : 18, glow: picking),
    ],
    pin: to,
  );
}
