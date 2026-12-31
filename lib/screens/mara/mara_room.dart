import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../mara/pages.dart';
import '../../mara/plots.dart';
import '../../mara/providers.dart';
import '../../mara/series_plot.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/plots.dart';
import '../../server/jobs/job_run.dart';
import '../../server/plots/api.dart';
import '../../server/providers.dart';
import '../../ui/button.dart';
import '../../ui/job_running.dart';
import '../../ui/lock_notice.dart';
import '../../ui/page_notice.dart';
import '../../ui/page_row.dart';
import '../../ui/progress_line.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../ui/text.dart';
import '../../wisp/access.dart';
import '../project/project_root.dart';
import 'mara_page_screen.dart';
import 'open_plot.dart';
import 'plots/found_plots_sheet.dart';
import 'plots/plot_mode_icons.dart';
import 'plots/plot_series_sheet.dart';
import 'plots/start_plot_sheet.dart';

/// The room once it has arrived: the desk's landing (`MaraHome`) — find the
/// plot lines the book runs, start one by hand, or plot the whole series,
/// then the book's plots, each an outline, a board or a conversation. Chapters is not a door, as on
/// the desk: the plan is reached from the ledge on the outline and the board
/// — and from here only while a proposal waits on it.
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

    final Widget findButton;
    if (make.running) {
      findButton = GkButton(
        wide: true,
        label: 'Writing the plot',
        leading: Icon(LucideIcons.sparkles, size: 16, color: Ds.accent),
        disabled: true,
        onPressed: null,
      );
    } else if (found != null && !find.running) {
      findButton = GkButton(
        wide: true,
        label: 'Pick from the plots found',
        leading: Icon(LucideIcons.sparkles, size: 16, color: Ds.accent),
        onPressed: () => _showFound(context, ref),
      );
    } else {
      findButton = GkButton(
        wide: true,
        label: find.running ? 'Finding the plots' : 'Find the plots in your book',
        leading: Icon(LucideIcons.sparkles, size: 16, color: Ds.accent),
        disabled: find.running,
        onPressed: () => _find(context, ref),
      );
    }

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoomTitleBar(title: room.title, onBack: back),
            Expanded(
              child: RefreshIndicator(
                color: Ds.accent,
                backgroundColor: Ds.panel,
                onRefresh: () {
                  ref.invalidate(foundPlotsProvider(projectId));
                  return ref.refresh(plotsProvider(projectId).future);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 12, DsGeom.panelPad, 40),
                  children: [
                    Eyebrow(project?.project.displayTitle ?? 'Project', color: Ds.low),
                    const SizedBox(height: 8),
                    const BrandTitle('Find your plot'),
                    const SizedBox(height: 8),
                    UiText(
                      readable
                          ? 'Mara reads your book and finds the plot lines it runs. Pick one, then work it as an outline, as cards, or by talking it through.'
                          : 'Nothing to read yet, so start a plot yourself: as an outline, as cards, or by talking it through.',
                      color: Ds.mid,
                    ),
                    const SizedBox(height: 24),
                    if (readable) ...[
                      findButton,
                      // The run's own line, spinner and all, goes under the button.
                      if (make.running || find.running)
                        ProgressLine(
                          make.running
                              ? jobProgressLine(make.progress, 'Writing the plot from your book')
                              : jobProgressLine(find.progress, 'Reading the book'),
                        ),
                      const SizedBox(height: 10),
                    ],
                    GkButton(
                      wide: true,
                      variant: ButtonVariant.outline,
                      label: 'Start a plot by hand',
                      onPressed: () => _startByHand(context, ref),
                    ),
                    const SizedBox(height: 10),
                    GkButton(
                      wide: true,
                      variant: ButtonVariant.outline,
                      label: series.running ? 'Plotting your series' : 'Plot your series',
                      leading: const Icon(LucideIcons.libraryBig, size: 16),
                      // Its series is read off the project.
                      disabled: series.running || project == null,
                      onPressed: () => _plotSeries(context, ref, project!.project.seriesId),
                    ),
                    if (series.running) ...[
                      ProgressLine(jobProgressLine(series.progress, 'Reading the books')),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                        child: UiText(
                          "You can leave this page. The plot will be in your list when it's laid out.",
                          step: DsText.ui,
                          color: Ds.low,
                        ),
                      ),
                    ],
                    if (series.error case final error? when !series.running) ...[
                      const SizedBox(height: 12),
                      PageNotice(error, error: true),
                    ],
                    if (error != null && !find.running && !make.running) ...[
                      const SizedBox(height: 12),
                      PageNotice(error, error: true),
                    ],
                    if (outline != null && outline.pending) ...[
                      const SizedBox(height: 20),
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
                    if (plots.value case final list? when list.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const Padding(padding: EdgeInsets.only(left: 8, bottom: 4), child: Eyebrow('Plots')),
                      for (final plot in list)
                        PageRow(
                          icon: plotModeIcon(plot.mode),
                          label: plot.title,
                          description: plot.about.isNotEmpty ? plot.about : plotModeLabel(plot.mode),
                          descriptionLines: 2,
                          onOpen: () => openPlot(context, ref, plot),
                        ),
                    ],
                  ],
                ),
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

  Future<void> _startByHand(BuildContext context, WidgetRef ref) async {
    final start = await showStartPlotSheet(context);
    if (start == null || !context.mounted) return;
    final name = start.name.isEmpty ? null : start.name;
    switch (start.mode) {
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
