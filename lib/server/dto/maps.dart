import 'json.dart';

// The series' drawn maps, as the phone reads them: the list, and one map's
// picture with the schema its names are lettered from. Mirrors `MapSummary`,
// `Map` and `MapDrawing` in openapi.yaml; the scale and the trips are the
// desk's and are not read here. Diff against it when the contract moves.

/// `[x, y]` in drawing space: x 0–1000 across, y 0–`height` down.
typedef MapPoint = (double, double);

MapPoint _point(dynamic value) {
  final list = value as List? ?? const [];
  return (list.isNotEmpty ? asDouble(list[0]) : 0, list.length > 1 ? asDouble(list[1]) : 0);
}

List<MapPoint> _points(dynamic value) => (value as List? ?? const []).map(_point).toList();

class MapSummary {
  const MapSummary({required this.id, required this.name});
  final String id;
  final String name;

  factory MapSummary.fromJson(Json json) => MapSummary(id: asString(json['id']), name: asString(json['name']));
}

class MapsResponse {
  const MapsResponse({required this.maps});
  final List<MapSummary> maps;

  factory MapsResponse.fromJson(Json json) =>
      MapsResponse(maps: asJsonList(json['maps']).map(MapSummary.fromJson).toList());
}

/// Where a map's picture renders from: `/api/series/{seriesId}/assets/{assetId}`.
typedef MapPicture = ({String seriesId, String assetId});

class MapDetail {
  const MapDetail({required this.id, required this.name, required this.drawn, this.picture, required this.drawing});
  final String id;
  final String name;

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
  final List<MapArea> areas;
  final List<MapLine> lines;
  final List<MapPlace> places;
  final List<MapLabel> labels;

  factory MapDrawing.fromJson(Json json) => MapDrawing(
    width: asDouble(json['width'], 1000),
    height: asDouble(json['height'], 700),
    overlay: json['lettering'] == 'overlay',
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
