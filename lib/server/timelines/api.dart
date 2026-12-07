import '../client.dart';
import '../dto/json.dart';
import '../dto/timelines.dart';

/// GET /api/series/{id}/timelines — every timeline of the series, top of the
/// stack first, each with its points in track order. Gated on
/// `room.revenant` (free).
Future<List<Timeline>> listTimelines(String seriesId) async {
  final res = await apiFetch('/api/series/$seriesId/timelines');
  return asJsonList(res.jsonObject()['timelines']).map(Timeline.fromJson).toList();
}
