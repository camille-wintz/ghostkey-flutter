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

String _point(String seriesId, TimelinePoint point) =>
    '/api/series/$seriesId/timelines/${point.timelineId}/points/${point.id}';

/// PATCH …/points/{pointId} — only the fields in `patch` change; an `at` of
/// null makes the point undated. A new time moves it along its track.
Future<TimelinePoint> patchTimelinePoint(String seriesId, TimelinePoint point, Json patch) async {
  final res = await apiFetch(_point(seriesId, point), method: 'PATCH', body: patch);
  return TimelinePoint.fromJson(asJson(res.jsonObject()['point']));
}

/// POST …/points/{pointId}/when — date a point from what the author typed. A
/// date, or a length after the dated point before it, is read by code and
/// free; anything else ("after the duel") is one paid model call. 422
/// `unreadable` when the words don't say when.
Future<TimelinePoint> dateTimelinePoint(String seriesId, TimelinePoint point, String text) async {
  final res = await apiFetch('${_point(seriesId, point)}/when', method: 'POST', body: {'text': text});
  return TimelinePoint.fromJson(asJson(res.jsonObject()['point']));
}

/// DELETE …/points/{pointId} — off every timeline it is on.
Future<void> deleteTimelinePoint(String seriesId, TimelinePoint point) async {
  await apiFetch(_point(seriesId, point), method: 'DELETE');
}
