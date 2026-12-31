import '../client.dart';
import '../dto/json.dart';
import '../dto/projects.dart';

/// The caller's series, with live book counts. An implicit series (one the
/// author has not named) is in the list; what is drawn leaves it out.
Future<List<Series>> listSeries() async {
  final res = await apiFetch('/api/series');
  return asJsonList(res.jsonObject()['series']).map(Series.fromJson).toList();
}

String _books(String seriesId) => '/api/series/${Uri.encodeComponent(seriesId)}/books';

List<SeriesBook> _seriesBooks(ApiResponse res) =>
    asJsonList(res.jsonObject()['books']).map(SeriesBook.fromJson).toList();

/// GET /api/series/{id}/books — every live book of the series, first book first.
Future<List<SeriesBook>> listSeriesBooks(String seriesId) async => _seriesBooks(await apiFetch(_books(seriesId)));

/// PUT /api/series/{id}/books — the reading order, the whole list of ids,
/// first book first. Answers with every book in the new order.
Future<List<SeriesBook>> orderSeriesBooks(String seriesId, List<String> ids) async =>
    _seriesBooks(await apiFetch(_books(seriesId), method: 'PUT', body: {'ids': ids}));

/// A new, empty series. A name already used is refused with `name_taken`.
Future<Series> createSeries(String name) async {
  final res = await apiFetch('/api/series', method: 'POST', body: {'name': name});
  return Series.fromJson(asJson(res.jsonObject()['series']));
}
