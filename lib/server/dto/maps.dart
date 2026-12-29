import 'jobs.dart';
import 'json.dart';

// The series' drawn maps, as the phone reads them: the list, one map's
// picture with the schema its names are lettered from, its scale and its
// trips, and the book's place index (who is where, chapter by chapter).
// Mirrors `MapSummary`, `Map`, `MapDrawing`, `MapTrip*` and
// `PlaceIndexResult` in openapi.yaml. Diff against it when the contract moves.

/// `[x, y]` in drawing space: x 0–1000 across, y 0–`height` down.
typedef MapPoint = (double, double);

MapPoint _point(dynamic value) {
  final list = value as List? ?? const [];
  return (list.isNotEmpty ? asDouble(list[0]) : 0, list.length > 1 ? asDouble(list[1]) : 0);
}

List<MapPoint> _points(dynamic value) => (value as List? ?? const []).map(_point).toList();

MapPoint? _pointOrNull(dynamic value) => value is List && value.length >= 2 ? _point(value) : null;

class MapSummary {
  const MapSummary({required this.id, required this.name, required this.updatedAt});
  final String id;
  final String name;
  final String updatedAt;

  factory MapSummary.fromJson(Json json) =>
      MapSummary(id: asString(json['id']), name: asString(json['name']), updatedAt: asString(json['updated_at']));
}

class MapsResponse {
  const MapsResponse({required this.maps});
  final List<MapSummary> maps;

  factory MapsResponse.fromJson(Json json) =>
      MapsResponse(maps: asJsonList(json['maps']).map(MapSummary.fromJson).toList());
}

/// Where a map's picture renders from: `/api/series/{seriesId}/assets/{assetId}`.
typedef MapPicture = ({String seriesId, String assetId});

enum MapUnit {
  km,
  mi,
  league;

  static MapUnit fromWire(dynamic value) => values.firstWhere((u) => u.name == value, orElse: () => km);
}

class MapDetail {
  const MapDetail({
    required this.id,
    required this.name,
    required this.drawn,
    this.picture,
    required this.drawing,
    required this.across,
    required this.unit,
    required this.trips,
  });
  final String id;
  final String name;

  /// How much world the sheet's width covers, in [unit]; null until the
  /// author says. A trip can't be timed without it.
  final double? across;
  final MapUnit unit;
  final List<MapTrip> trips;

  /// False while the map's conversation is still asking about the geography.
  final bool drawn;

  /// Null on maps from before 2026-12-03, and on one whose picture was deleted.
  final MapPicture? picture;
  final MapDrawing drawing;

  factory MapDetail.fromJson(Json json) {
    final picture = json['picture'];
    return MapDetail(
      id: asString(json['id']),
      name: asString(json['name']),
      drawn: asBool(json['drawn'], true),
      picture: picture is Map
          ? (seriesId: asString(picture['series_id']), assetId: asString(picture['asset_id']))
          : null,
      drawing: MapDrawing.fromJson(json['drawing'] is Map ? asJson(json['drawing']) : const {}),
      across: json['across'] is num ? asDouble(json['across']) : null,
      unit: MapUnit.fromWire(json['unit']),
      trips: asJsonList(json['trips']).map(MapTrip.fromJson).toList(),
    );
  }

  static MapDetail fromResponse(Json json) => MapDetail.fromJson(asJson(json['map']));
}

class MapArea {
  const MapArea({required this.kind, required this.name, required this.outline});
  final String kind;
  final String? name;
  final List<MapPoint> outline;
}

class MapLine {
  const MapLine({required this.kind, required this.name, required this.path});
  final String kind;
  final String? name;
  final List<MapPoint> path;
}

class MapPlace {
  const MapPlace({required this.id, required this.name, required this.kind, required this.x, required this.y});
  final String id;
  final String name;

  /// capital, city, town, village, fort, port, landmark.
  final String kind;
  final double x;
  final double y;
}

class MapLabel {
  const MapLabel({required this.kind, required this.text, required this.x, required this.y});

  /// sea, region, island.
  final String kind;
  final String text;
  final double x;
  final double y;
}

/// The schema behind a map's picture: its landmarks and names in a space
/// 1000 wide and as tall as the picture's proportions make it.
class MapDrawing {
  const MapDrawing({
    required this.width,
    required this.height,
    required this.overlay,
    this.modern = false,
    required this.areas,
    required this.lines,
    required this.places,
    required this.labels,
  });
  final double width;
  final double height;

  /// The picture carries no names and the client letters them from here
  /// (every map since 2026-12-03). False: the names are painted in.
  final bool overlay;

  /// The picture is a present-day map on white (`look`), so its names sit on
  /// white paper. False: aged parchment.
  final bool modern;
  final List<MapArea> areas;
  final List<MapLine> lines;
  final List<MapPlace> places;
  final List<MapLabel> labels;

  factory MapDrawing.fromJson(Json json) => MapDrawing(
    width: asDouble(json['width'], 1000),
    height: asDouble(json['height'], 700),
    overlay: json['lettering'] == 'overlay',
    modern: json['look'] == 'modern',
    areas: [
      for (final a in asJsonList(json['areas']))
        MapArea(kind: asString(a['kind']), name: a['name'] as String?, outline: _points(a['outline'])),
    ],
    lines: [
      for (final l in asJsonList(json['lines']))
        MapLine(kind: asString(l['kind']), name: l['name'] as String?, path: _points(l['path'])),
    ],
    places: [
      for (final p in asJsonList(json['places']))
        MapPlace(
          id: asString(p['id']),
          name: asString(p['name']),
          kind: asString(p['kind'], 'town'),
          x: asDouble(p['x']),
          y: asDouble(p['y']),
        ),
    ],
    labels: [
      for (final l in asJsonList(json['labels']))
        MapLabel(
          kind: asString(l['kind'], 'region'),
          text: asString(l['text']),
          x: asDouble(l['x']),
          y: asDouble(l['y']),
        ),
    ],
  );
}

// ── Trips ───────────────────────────────────────────────────────────────

enum TripStatus {
  routed,
  placeMissing,
  noWay,
  asking;

  static TripStatus fromWire(dynamic value) => switch (value) {
    'place_missing' => placeMissing,
    'no_way' => noWay,
    'asking' => asking,
    _ => routed,
  };
}

/// One stretch of a route, over one kind of ground.
class MapTripLeg {
  const MapTripLeg({required this.ground, required this.name, required this.distance});

  /// road, plain, forest, hills, mountains, marsh, desert, sea, lake, air.
  final String ground;
  final String? name;
  final double distance;

  factory MapTripLeg.fromJson(Json json) => MapTripLeg(
    ground: asString(json['ground'], 'plain'),
    name: json['name'] as String?,
    distance: asDouble(json['distance']),
  );
}

/// One part of a trip made one way. A jump (a portal, a spell) crosses no
/// ground and is drawn as a dotted line between its ends.
class MapTripFragment {
  const MapTripFragment({
    required this.from,
    required this.to,
    required this.way,
    required this.jump,
    required this.status,
    required this.line,
    required this.days,
    required this.hoursPerDay,
    required this.legs,
    required this.fords,
  });
  final String from;
  final String to;
  final String way;
  final bool jump;
  final TripStatus status;

  /// What to draw over the picture: the traced way while there is one, else
  /// the planner's corners.
  final List<MapPoint> line;
  final double days;

  /// How long a day of this way is; a jump's days are whole.
  final double hoursPerDay;
  final List<MapTripLeg> legs;
  final int fords;

  factory MapTripFragment.fromJson(Json json) {
    final traced = _points(json['traced']);
    final profile = json['profile'];
    return MapTripFragment(
      from: asString(json['from']),
      to: asString(json['to']),
      way: asString(json['way']),
      jump: json['kind'] == 'jump',
      status: TripStatus.fromWire(json['status']),
      line: traced.length >= 2 ? traced : _points(json['path']),
      days: asDouble(json['days']),
      hoursPerDay: profile is Map ? asDouble(profile['hours_per_day'], 24) : 24,
      legs: asJsonList(json['legs']).map(MapTripLeg.fromJson).toList(),
      fords: asInt(json['fords']),
    );
  }
}

class MapTripResult {
  const MapTripResult({
    required this.status,
    required this.missing,
    required this.unit,
    required this.distance,
    required this.days,
    required this.fragments,
    required this.notes,
    required this.questions,
    required this.fromAt,
    required this.toAt,
  });
  final TripStatus status;

  /// The places a fragment names that the map no longer draws.
  final List<String> missing;
  final MapUnit unit;
  final double distance;
  final double days;
  final List<MapTripFragment> fragments;
  final List<String> notes;

  /// What the planner asks while [status] is asking.
  final List<JobQuestion> questions;

  /// Where an end the author placed as a dot stands; null for a named place.
  final MapPoint? fromAt;
  final MapPoint? toAt;

  factory MapTripResult.fromJson(Json json) {
    final ends = json['ends'] is Map ? asJson(json['ends']) : const <String, dynamic>{};
    return MapTripResult(
      status: TripStatus.fromWire(json['status']),
      missing: asStringList(json['missing']),
      unit: MapUnit.fromWire(json['unit']),
      distance: asDouble(json['distance']),
      days: asDouble(json['days']),
      fragments: asJsonList(json['fragments']).map(MapTripFragment.fromJson).toList(),
      notes: asStringList(json['notes']),
      questions: asJsonList(json['questions']).map(JobQuestion.fromJson).toList(),
      fromAt: _pointOrNull(ends['from']),
      toAt: _pointOrNull(ends['to']),
    );
  }
}

class MapTrip {
  const MapTrip({required this.id, required this.from, required this.to, required this.mode, required this.result});
  final String id;
  final String from;
  final String to;

  /// How the travellers go, as the author typed it; may be empty.
  final String mode;
  final MapTripResult result;

  factory MapTrip.fromJson(Json json) => MapTrip(
    id: asString(json['id']),
    from: asString(json['from']),
    to: asString(json['to']),
    mode: asString(json['mode']),
    result: MapTripResult.fromJson(json['result'] is Map ? asJson(json['result']) : const {}),
  );
}

// ── The place index: who is where ───────────────────────────────────────

/// A place a chapter puts someone, and what holds it.
typedef PlaceStop = ({String place, String? within});

class CharacterWhereabouts {
  const CharacterWhereabouts({required this.name, required this.stops});
  final String name;

  /// In the chapter's order; the last is where it leaves them.
  final List<PlaceStop> stops;

  factory CharacterWhereabouts.fromJson(Json json) => CharacterWhereabouts(
    name: asString(json['name']),
    stops: [for (final s in asJsonList(json['stops'])) (place: asString(s['place']), within: s['within'] as String?)],
  );
}

class ChapterWhereabouts {
  const ChapterWhereabouts({required this.chapter, required this.docId, required this.people});

  /// The chapter's filename.
  final String chapter;
  final String docId;

  /// Null for a chapter with no prose, or one whose reading couldn't be used.
  final List<CharacterWhereabouts>? people;
}

/// A finished `place_index` run's answer: every chapter with where its people
/// are, the places those name, and the ways the book's people travel.
class PlaceIndex {
  const PlaceIndex({required this.chapters, required this.withinOf, required this.ways});
  final List<ChapterWhereabouts> chapters;

  /// What holds each of the book's places, by name.
  final Map<String, String?> withinOf;

  /// The ways the book's people travel, the most used first.
  final List<String> ways;

  /// Null when [result] isn't one (an older run's shape).
  static PlaceIndex? read(Object? result) {
    if (result is! Map || result['chapters'] is! List || result['places'] is! List) return null;
    final json = asJson(result);
    return PlaceIndex(
      chapters: [
        for (final c in asJsonList(json['chapters']))
          ChapterWhereabouts(
            chapter: asString(c['chapter']),
            docId: asString(c['doc_id']),
            people: c['people'] is List ? asJsonList(c['people']).map(CharacterWhereabouts.fromJson).toList() : null,
          ),
      ],
      withinOf: {for (final p in asJsonList(json['places'])) asString(p['name']): p['within'] as String?},
      ways: [for (final w in asJsonList(json['transport'])) asString(w['name'])],
    );
  }
}

/// A sketch looked at before it becomes a map (`POST …/maps/sketch-check`):
/// the upright copy to use from here on, how far it was turned, whether it is
/// a finished map (kept as it is, or changed as the author lists), and the books' places a map
/// of its name should show that it leaves out.
class MapSketchCheck {
  const MapSketchCheck({
    required this.sketchItemId,
    required this.turned,
    required this.finished,
    required this.missing,
  });
  final String sketchItemId;

  /// Degrees, clockwise: 0, 90, 180 or 270.
  final int turned;
  final bool finished;
  final List<({String name, String? hint})> missing;

  factory MapSketchCheck.fromJson(Json json) => MapSketchCheck(
    sketchItemId: asString(json['sketch_item_id']),
    turned: asInt(json['turned']),
    finished: asBool(json['finished']),
    missing: [for (final m in asJsonList(json['missing'])) (name: asString(m['name']), hint: m['hint'] as String?)],
  );
}

/// What the author chose for a checked sketch (`MapSketchUse`): kept as the
/// picture or redrawn, and where each place it left out goes. An addition
/// with an empty `where` is left off. `changes` is what to make different on a
/// finished map that is redrawn, empty for a sketch.
typedef SketchUse = ({String sketchItemId, bool keep, List<({String name, String where})> additions, String changes});
