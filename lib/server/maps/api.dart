import '../client.dart';
import '../dto/maps.dart';

/// The series' maps, oldest first. Every book of the series lists the same.
Future<List<MapSummary>> listMaps(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/maps');
  return MapsResponse.fromJson(res.jsonObject()).maps;
}

/// One map whole: its picture and the drawing its names are lettered from.
Future<MapDetail> getMap(String projectId, String mapId) async {
  final res = await apiFetch('/api/projects/$projectId/maps/$mapId');
  return MapDetail.fromResponse(res.jsonObject());
}
