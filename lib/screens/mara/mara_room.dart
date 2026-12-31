import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../mara/pages.dart';
import '../../mara/plots.dart';
import '../../mara/providers.dart';
import '../../mara/series_plot.dart';
import '../../rooms/icons.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/plots.dart';
import '../../server/jobs/job_run.dart';
import '../../server/plots/api.dart';
import '../../server/providers.dart';
import '../../ui/book_bar.dart';
import '../../ui/job_running.dart';
import '../../ui/lock_notice.dart';
import '../../ui/page_notice.dart';
import '../../ui/page_row.dart';
import '../../ui/progress_line.dart';
import '../../ui/state_screen.dart';
import '../../ui/text.dart';
import '../../wisp/access.dart';
import '../project/project_root.dart';
import 'mara_page_screen.dart';
import 'open_plot.dart';
import 'plot_landing.dart';
import 'plots/found_plots_sheet.dart';
import 'plots/plot_menu.dart';
import 'plots/plot_series_sheet.dart';
import 'plots/plots_list.dart';
import 'plots/start_plot_sheet.dart';

/// The room once it has arrived: the book's plots ([PlotsList]), each an
/// outline, a board or a conversation drawn as the shape it takes, with a new
/// one (the whole series' too) and Find at the foot. Chapters is not a door, as
/// on the desk: the plan is reached from the ledge on the outline and the board
/// — and from here only while a proposal waits on it. Before the first plot it
/// is [PlotLanding].
class MaraRoom extends ConsumerWidget {
  const MaraRoom({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final room = roomFor(RoomKey.mara);
    void back() => Navigator.of(context).pop();

    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return StateScreen(message: 'Mara is part of $plan.', actionLabel: 'Back to project', onAction: back);
    }

    // A Find this page watched land opens its list; a make, what it made.
    ref.listen<JobRunState>(findPlotsRunProvider(projectId), (prev, next) {
      if (prev?.running != true || next.running || next.error != null) return;
      _showFound(context, ref);
    });
    void openLanded(String? plotId) {
      if (plotId == null) return;
      getPlot(projectId, plotId)
          .then((plot) {
            if (context.mounted) openPlot(context, ref, plot);
          })
          .catchError((Object e) => debugPrint('[mara] the made plot did not open: $e'));
    }

    ref.listen<JobRunState>(makePlotRunProvider(projectId), (prev, next) {
      if (prev?.running != true || next.running || next.error != null) return;
      openLanded(ref.read(makePlotRunProvider(projectId).notifier).landedOn);
    });
    ref.listen<JobRunState>(seriesPlotRunProvider(projectId), (prev, next) {
      if (prev?.running != true || next.running || next.error != null) return;
      openLanded(ref.read(seriesPlotRunProvider(projectId).notifier).landedOn);
    });

    final project = ref.watch(projectProvider(projectId)).value;
    final words = project == null ? null : manuscriptWords(project.chapters);
    final readable = words != 0 && !tooShortForWholeBook(project);
    final plots = ref.watch(plotsProvider(projectId));
    final found = ref.watch(foundPlotsProvider(projectId)).value;
    final find = ref.watch(findPlotsRunProvider(projectId));
    final make = ref.watch(makePlotRunProvider(projectId));
    final series = ref.watch(seriesPlotRunProvider(projectId));
    final outline = ref.watch(authoredOutlineProvider(projectId)).value;
    final error = find.error ?? make.error;

    if (plots.isLoading && !plots.hasValue) {
      return const Scaffold(body: StateScreen(spinner: true, message: 'Opening Mara…'));
    }
    final failed = (find.running || make.running ? null : error) ?? (series.running ? null : series.error);
    final status = [
      if (make.running)
        ProgressLine(jobProgressLine(make.progress, 'Writing the plot from your book'))
      else if (find.running)
        ProgressLine(jobProgressLine(find.progress, 'Reading the book')),
      if (series.running) ...[
        ProgressLine(jobProgressLine(series.progress, 'Reading the books')),
        UiText(
          "You can leave this page. The plot will be in your list when it's laid out.",
          step: DsText.ui,
          color: Ds.low,
          align: TextAlign.center,
        ),
      ],
      if (failed != null) PageNotice(failed, error: true),
    ];
    final onFind = !readable || make.running || find.running
        ? null
        : () => found != null ? _showFound(context, ref) : _find(context, ref);

    if ((plots.value?.isEmpty ?? false) && !(outline?.pending ?? false)) {
      return Scaffold(
        backgroundColor: Ds.void_,
        body: PlotLanding(
          book: project?.project.displayTitle,
          findLabel: make.running
              ? 'Writing the plot'
              : find.running
              ? 'Finding the plots'
              : found != null
              ? 'Pick from the plots found'
              : 'Find the beats in my draft',
          onFind: onFind,
          seriesLabel: series.running ? 'Plotting your series' : 'Plot your series',
          onSeries: series.running || project == null
              ? null
              : () => _plotSeries(context, ref, project.project.seriesId),
          onBeatSheet: () => openBoardPicker(context, ref),
          onTalk: () => startPlot(context, ref, mode: PlotMode.chat, ask: 'Help me plot my novel.'),
          onBoards: () => openBoardPicker(context, ref),
          onBack: back,
          onBeat: (beat) => startPlot(
            context,
            ref,
            mode: PlotMode.chat,
            ask: 'Help me plot my novel, starting from this beat: $beat',
          ),
          status: status,
        ),
      );
    }

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BookBar(book: project?.project.displayTitle ?? room.title, mark: RoomMark.mara, onBack: back),
            Expanded(
              child: PlotsList(
                plots: plots.value ?? const [],
                boards: ref.watch(storyMapsProvider(projectId)).value ?? const [],
                structures: ref.watch(knownTemplatesProvider),
                onOpen: (plot) => openPlot(context, ref, plot),
                onHold: (plot) => showPlotMenu(context, ref, plot),
                // The series is read off the project.
                onNew: () => _new(context, ref, series.running ? null : project?.project.seriesId),
                findLabel: make.running
                    ? 'Writing…'
                    : find.running
                    ? 'Finding…'
                    : found != null
                    ? 'Pick a plot'
                    : 'Find plots',
                found: found != null && !make.running && !find.running,
                onFind: onFind,
                onRefresh: () {
                  ref.invalidate(foundPlotsProvider(projectId));
                  ref.invalidate(storyMapsProvider(projectId));
                  return ref.refresh(plotsProvider(projectId).future);
                },
                status: [
                  ...status,
                  if (outline != null && outline.pending)
                    PageRow(
                      icon: MaraPage.chapters.icon,
                      label: MaraPage.chapters.label,
                      description: MaraPage.chapters.description,
                      status: outline.changeset != null
                          ? 'Changes proposed — review them'
                          : 'Chapters proposed — review them',
                      onOpen: () => openMaraPage(context, MaraPage.chapters),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _find(BuildContext context, WidgetRef ref) {
    final gate = ref.read(capabilityProvider(findPlotCapability));
    if (!gate.granted) return explainLock(context, gate, 'Find plot');
    ref.read(findPlotsRunProvider(ProjectScope.of(context)).notifier).find();
  }

  /// The found list: each line is worked from its own card. An outline or a
  /// board is the server's run; a conversation is started here, with the line
  /// as its first message.
  Future<void> _showFound(BuildContext context, WidgetRef ref) async {
    final projectId = ProjectScope.of(context);
    final candidates = await ref.read(foundPlotsProvider(projectId).future);
    final plots = ref.read(plotsProvider(projectId)).value ?? const <Plot>[];
    if (candidates == null || !context.mounted) return;
    final answer = await showFoundPlotsSheet(context, candidates: candidates, plots: plots, canRefind: true);
    if (answer == null || !context.mounted) return;
    if (answer.refind) return ref.read(findPlotsRunProvider(projectId).notifier).find(force: true);
    if (answer.open case final plot?) return openPlot(context, ref, plot);
    final (line, mode) = (answer.pick!, answer.mode!);
    if (mode == PlotMode.chat) {
      return startPlot(
        context,
        ref,
        mode: mode,
        line: line,
        ask: 'Let\'s work on the plot line "${line.name}": ${line.about}',
      );
    }
    return ref.read(makePlotRunProvider(projectId).notifier).make(line, mode);
  }

  /// Plot your series: a shape opens at once; the books are the server's run,
  /// which this page watches.
  Future<void> _plotSeries(BuildContext context, WidgetRef ref, String seriesId) async {
    final projectId = ProjectScope.of(context);
    final choice = await showPlotSeriesSheet(context, projectId: projectId, seriesId: seriesId);
    if (choice == null || !context.mounted) return;
    if (!choice.fromBooks) return startSeriesPlot(context, ref, choice);
    final gate = ref.read(capabilityProvider(findPlotCapability));
    if (!gate.granted) return explainLock(context, gate, 'Find plot');
    return ref.read(seriesPlotRunProvider(projectId).notifier).fromBooks(choice.mode);
  }

  /// A new plot by hand; or the series', while [seriesId] says there is one to
  /// plot and none is being made.
  Future<void> _new(BuildContext context, WidgetRef ref, String? seriesId) async {
    final start = await showStartPlotSheet(context, series: seriesId != null);
    if (start == null || !context.mounted) return;
    final name = start.name.isEmpty ? null : start.name;
    switch (start.mode) {
      case null:
        return _plotSeries(context, ref, seriesId!);
      case PlotMode.cards:
        return openBoardPicker(context, ref);
      case PlotMode.chat:
        return startPlot(
          context,
          ref,
          mode: PlotMode.chat,
          name: name,
          ask: name == null ? 'Help me plot my novel.' : 'Help me plot "$name".',
        );
      case PlotMode.outline:
        return startPlot(context, ref, mode: PlotMode.outline, name: name);
    }
  }
}
