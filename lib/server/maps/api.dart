import '../client.dart';
import '../dto/json.dart';
import '../dto/maps.dart';
import '../jobs/api.dart';

/// The series' maps, oldest first. Every book of the series lists the same.
Future<List<MapSummary>> listMaps(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/maps');
  return MapsResponse.fromJson(res.jsonObject()).maps;
}

/// A new map from the book. With [askFirst] the server finds what the books
/// leave open first; when there is any the map comes back undrawn and its
/// conversation asks. Takes up to two minutes when it draws.
Future<MapDetail> createMapFromBook(String projectId, String name, {bool askFirst = true}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/maps',
    method: 'POST',
    body: {'from': 'book', 'name': name, if (askFirst) 'ask_first': true},
    timeout: mapDrawTimeout,
  );
  return MapDetail.fromResponse(res.jsonObject());
}

/// A new map from a checked sketch: kept as drawn, or redrawn as a finished
/// map, with the places it left out added.
Future<MapDetail> createMapFromSketch(String projectId, String name, SketchUse use) async {
  final res = await apiFetch(
    '/api/projects/$projectId/maps',
    method: 'POST',
    body: {'from': 'sketch', 'name': name, ..._sketchBody(use)},
    timeout: mapDrawTimeout,
  );
  return MapDetail.fromResponse(res.jsonObject());
}

/// Look a sketch in the library over before it becomes a map called [name]:
/// turned upright, and the places it leaves out. Waits on the book's place
/// index, so it shares the draw's patience.
Future<MapSketchCheck> checkSketch(String projectId, String sketchItemId, String name) async {
  final res = await apiFetch(
    '/api/projects/$projectId/maps/sketch-check',
    method: 'POST',
    body: {'sketch_item_id': sketchItemId, 'name': name},
    timeout: mapDrawTimeout,
  );
  return MapSketchCheck.fromJson(res.jsonObject());
}

/// The map's conversation, made the first time it is asked for. It redraws
/// the map from what the author asks.
Future<String> openMapChat(String projectId, String mapId) async {
  final res = await apiFetch('/api/projects/$projectId/maps/$mapId/chat', method: 'POST', body: const {});
  return asString(res.jsonObject()['session_id']);
}

Map<String, dynamic> _sketchBody(SketchUse use) => {
  'sketch_item_id': use.sketchItemId,
  'keep': use.keep,
  'additions': [for (final a in use.additions) {'name': a.name, 'where': a.where}],
  'changes': use.changes,
};

/// A draw is one to two minutes; the client's default gives up long before.
const mapDrawTimeout = Duration(minutes: 4);

/// One map whole: its picture, the drawing its names are lettered from, its
/// scale and its trips.
Future<MapDetail> getMap(String projectId, String mapId) async {
  final res = await apiFetch('/api/projects/$projectId/maps/$mapId');
  return MapDetail.fromResponse(res.jsonObject());
}

/// How wide the sheet is in the world. Every trip is routed again with it.
Future<MapDetail> setMapScale(String projectId, String mapId, {required double across, required MapUnit unit}) async {
  final res = await apiFetch(
    '/api/projects/$projectId/maps/$mapId',
    method: 'PATCH',
    body: {'across': across, 'unit': unit.name},
  );
  return MapDetail.fromResponse(res.jsonObject());
}

/// Take a trip off its map.
Future<void> deleteMapTrip(String projectId, String mapId, String tripId) async {
  await apiFetch('/api/projects/$projectId/maps/$mapId/trips/$tripId', method: 'DELETE');
}

/// The newest finished `place_index` run's answer, or null when the book has
/// none yet. The answer rides the job's row: there is no route of its own.
Future<PlaceIndex?> latestPlaceIndex(String projectId) async {
  final jobs = await listJobs(projectId);
  for (final job in jobs) {
    if (job.kind != 'place_index') continue;
    final index = PlaceIndex.read(job.result);
    if (index != null) return index;
  }
  return null;
}
