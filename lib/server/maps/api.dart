import '../client.dart';
import '../dto/maps.dart';
import '../jobs/api.dart';

/// The series' maps, oldest first. Every book of the series lists the same.
Future<List<MapSummary>> listMaps(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/maps');
  return MapsResponse.fromJson(res.jsonObject()).maps;
}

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
