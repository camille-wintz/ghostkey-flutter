import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../corkboard/providers.dart';
import '../ectoplasm/maps.dart';
import '../mara/series_plot.dart';
import '../media/library.dart';
import '../media/series_notes.dart';
import '../screens/apparition/providers.dart' as apparition;
import '../server/dto/projects.dart';
import '../server/projects/api.dart';
import '../server/providers.dart';
import '../server/series/api.dart';
import '../timelines/providers.dart';
import '../veil/providers.dart' as veil;

/// The four writes a move is made of, as the server takes them.
class SeriesWrites {
  const SeriesWrites();

  Future<Series> start(String name) => createSeries(name);
  Future<void> move(String projectId, String seriesId) => moveProjectToSeries(projectId, seriesId);
  Future<void> takeOut(String projectId) => makeProjectStandalone(projectId);
  Future<void> order(String seriesId, List<String> ids) => orderSeriesBooks(seriesId, ids);
}

final seriesWritesProvider = Provider<SeriesWrites>((ref) => const SeriesWrites());

// These take the container rather than a widget's ref, so a move that outlives
// its sheet still re-reads what it changed.

Future<void> moveBookToSeries(ProviderContainer container, String projectId, String seriesId) async {
  await container.read(seriesWritesProvider).move(projectId, seriesId);
  await _reread(container, projectId);
}

Future<void> takeBookOutOfSeries(ProviderContainer container, String projectId) async {
  await container.read(seriesWritesProvider).takeOut(projectId);
  await _reread(container, projectId);
}

Future<void> orderBooks(ProviderContainer container, String projectId, String seriesId, List<String> ids) async {
  await container.read(seriesWritesProvider).order(seriesId, ids);
  await _reread(container, projectId);
}

/// Everything whose answer belongs to the series. Most of it is keyed by
/// project, since it is reached through the open book, so the key alone does
/// not notice the move. Waits for the book itself, whose `series_id` the rooms
/// read: the write has landed by then, so a read that fails is not its error.
Future<void> _reread(ProviderContainer container, String projectId) async {
  container.invalidate(seriesByIdProvider);
  container.invalidate(projectsProvider);
  container.invalidate(seriesBooksProvider);
  container.invalidate(seriesPlotStartProvider(projectId));
  container.invalidate(veil.bibleProvider(projectId));
  container.invalidate(veil.dossiersProvider(projectId));
  container.invalidate(apparition.bibleProvider(projectId));
  container.invalidate(apparition.dossiersProvider(projectId));
  container.invalidate(libraryProvider(projectId));
  container.invalidate(librarySearchProvider);
  container.invalidate(seriesNoteProvider);
  container.invalidate(timelinesProvider);
  container.invalidate(mapsProvider(projectId));
  container.invalidate(mapProvider);
  container.invalidate(placeIndexProvider(projectId));
  container.invalidate(boardsProvider(projectId));
  container.invalidate(boardProvider);
  container.invalidate(researchRunsProvider(projectId));
  container.invalidate(researchRunProvider);
  container.invalidate(projectProvider(projectId));
  try {
    await container.read(projectProvider(projectId).future);
  } catch (_) {
    // The page draws the failed read itself.
  }
}
