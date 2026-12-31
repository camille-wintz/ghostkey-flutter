import '../client.dart';
import '../dto/json.dart';
import '../dto/plots.dart';

// Mara's library: /api/projects/:id/plots. Making a plot from the book is the
// `plots_from_book` job (mara/plots.dart); these are the rows.

String _plots(String projectId) => '/api/projects/$projectId/plots';

Plot _plot(ApiResponse res) => Plot.fromJson(asJson(res.jsonObject()['plot']));

/// Every plot of the book, in the author's order, without an outline's prose.
Future<List<Plot>> listPlots(String projectId) async {
  final res = await apiFetch(_plots(projectId));
  return asJsonList(res.jsonObject()['plots']).map(Plot.fromJson).toList();
}

/// One plot, an outline's prose included.
Future<Plot> getPlot(String projectId, String plotId) async =>
    _plot(await apiFetch('${_plots(projectId)}/${Uri.encodeComponent(plotId)}'));

/// An outline plot's prose as titled paragraphs, in order.
Future<List<OutlineParagraph>> listPlotParagraphs(String projectId, String plotId) async {
  final res = await apiFetch('${_plots(projectId)}/${Uri.encodeComponent(plotId)}/paragraphs');
  return asJsonList(res.jsonObject()['paragraphs']).map(OutlineParagraph.fromJson).toList();
}

/// Start a plot with no model run: an outline or a board by hand, or a
/// conversation (a found line talked through, with its [candidateKey]).
Future<Plot> createPlot(
  String projectId, {
  required PlotMode mode,
  String? name,
  String? about,
  String? line,
  String? candidateKey,
}) async => _plot(
  await apiFetch(
    _plots(projectId),
    method: 'POST',
    body: {
      'mode': mode.name,
      if (name != null && name.isNotEmpty) 'name': name,
      'about': ?about,
      'line': ?line,
      'candidate_key': ?candidateKey,
    },
  ),
);

/// An outline plot's prose, saved alone.
Future<Plot> patchPlotText(String projectId, String plotId, String text) async =>
    _plot(await apiFetch('${_plots(projectId)}/${Uri.encodeComponent(plotId)}', method: 'PATCH', body: {'text': text}));

/// Name a plot. A board's name is its plot's, so both change.
Future<Plot> renamePlot(String projectId, String plotId, String name) async =>
    _plot(await apiFetch('${_plots(projectId)}/${Uri.encodeComponent(plotId)}', method: 'PATCH', body: {'name': name}));

/// Throw a plot away with what it holds: its board or its prose for good, its
/// conversation into the Archive.
Future<void> deletePlot(String projectId, String plotId) async {
  await apiFetch('${_plots(projectId)}/${Uri.encodeComponent(plotId)}', method: 'DELETE');
}

/// What the book's series gives a series plot to start from.
Future<SeriesPlotStart> getSeriesPlotStart(String projectId) async =>
    SeriesPlotStart.fromJson((await apiFetch('${_plots(projectId)}/series')).jsonObject());

/// Start the plot of the book's series on a shape, a section a book: the
/// series structure [templateId], or freeform when null. [books] is how many,
/// where the shape does not say. No model runs; reading it off the books is
/// the `series_plot` job (mara/series_plot.dart).
Future<Plot> createSeriesPlot(
  String projectId, {
  required PlotMode mode,
  String? templateId,
  int? books,
  String? name,
}) async => _plot(
  await apiFetch(
    '${_plots(projectId)}/series',
    method: 'POST',
    body: {'mode': mode.name, 'template_id': templateId, 'books': books, 'name': ?name},
  ),
);
