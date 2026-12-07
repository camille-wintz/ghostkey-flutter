import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/plots.dart';
import '../server/jobs/api.dart';
import '../server/jobs/job_run.dart';
import '../server/plots/api.dart';
import '../server/providers.dart';
import 'providers.dart';

// Mara's plots and Find plot, as the desk's `usePlots` / `useFindPlots`: the
// book's plots are a list on the server, and Find is the `plots_from_book`
// job in two steps — `candidates` lists the lines the book runs, `make`
// writes the author's pick as an outline or a board (Opus, paid at spend). A
// conversation about a line needs no run: it is a POST /plots.

const String findPlotKind = 'plots_from_book';

/// Find plot's padlock (free, but a capability all the same).
const String findPlotCapability = 'mara.find_plot';

/// Every plot of the book, in the author's order.
final plotsProvider = FutureProvider.autoDispose.family<List<Plot>, String>((ref, projectId) => listPlots(projectId));

/// One plot, an outline's prose included.
final plotProvider = FutureProvider.autoDispose.family<Plot, ({String projectId, String plotId})>(
  (ref, key) => getPlot(key.projectId, key.plotId),
);

/// The list the newest finished Find made, kept on its job row until the
/// next Find; null before there is one.
final foundPlotsProvider = FutureProvider.autoDispose.family<List<PlotCandidate>?, String>((ref, projectId) async {
  final jobs = await listJobs(projectId);
  final found = jobs.where((j) => j.kind == findPlotKind && j.subject == 'candidates' && !j.isRunning);
  for (final job in found) {
    final list = PlotCandidate.listFrom(job.result);
    if (list != null) return list;
  }
  return null;
});

/// The plots already made from a found line — a line can be worked more than
/// one way, so it never reads as done.
List<Plot> madeFrom(PlotCandidate line, List<Plot> plots) => [
  for (final plot in plots)
    if (plot.candidateKey == line.key) plot,
];

/// Find: list the plot lines the book runs. Over an unchanged book the
/// server hands the last list back at once; [refind] asks for a new one.
class FindPlotsRun extends JobRun {
  FindPlotsRun(String projectId) : super((projectId: projectId, kind: findPlotKind, subject: 'candidates'));

  @override
  Duration get patience => const Duration(minutes: 20);

  Future<void> find({bool force = false}) => start({'step': 'candidates', if (force) 'force': true});

  // Before the state settles: the room opens the list the moment it does, and
  // must read the new one.
  @override
  void onFinished(Object? result) => ref.invalidate(foundPlotsProvider(key.projectId));

  @override
  void onLanded() {
    ref.invalidate(foundPlotsProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final findPlotsRunProvider = NotifierProvider.autoDispose.family<FindPlotsRun, JobRunState, String>(FindPlotsRun.new);

/// Make a found line as an outline or a board. [landedOn] is the plot it
/// made, for the room to open once the run is done.
class MakePlotRun extends JobRun {
  MakePlotRun(String projectId) : super((projectId: projectId, kind: findPlotKind, subject: 'make'));

  @override
  Duration get patience => const Duration(minutes: 20);

  String? landedOn;

  Future<void> make(PlotCandidate line, PlotMode mode) {
    landedOn = null;
    return start({'step': 'make', 'plot': line.raw, 'mode': mode.name}, tag: line.key);
  }

  @override
  void onFinished(Object? result) {
    final plotId = result is Map ? result['plot_id'] : null;
    landedOn = plotId is String ? plotId : null;
  }

  @override
  void onLanded() {
    ref.invalidate(plotsProvider(key.projectId));
    ref.invalidate(foundPlotsProvider(key.projectId));
    ref.invalidate(storyMapsProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final makePlotRunProvider = NotifierProvider.autoDispose.family<MakePlotRun, JobRunState, String>(MakePlotRun.new);
