import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../mara/providers.dart';
import '../../../mara/series_plot.dart';
import '../../../server/dto/plan.dart';
import '../../../server/dto/plots.dart';
import '../../../server/errors.dart';
import '../../../ui/button.dart';
import '../../../ui/page_notice.dart';
import '../../../ui/page_row.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'book_count.dart';
import 'plot_mode_icons.dart';
import 'series_book_order.dart';

/// Plot your series, the desk's `PlotSeriesModal` as a sheet: a question a
/// step, the bar's back undoing the last one. Null when it was closed.
/// [seriesId] is the series the book is in, whose reading order the plot
/// follows.
Future<SeriesPlotChoice?> showPlotSeriesSheet(
  BuildContext context, {
  required String projectId,
  required String seriesId,
}) {
  // Shared by the bar, which goes back, and the questions under it. Null
  // until the series has been counted.
  final steps = ValueNotifier<SeriesPlotSteps?>(null);
  return showGkSheet<SeriesPlotChoice>(
    context,
    header: ValueListenableBuilder(
      valueListenable: steps,
      builder: (context, now, _) => SheetHeader(
        eyebrow: 'Plot your series',
        onBack: now?.back == null ? null : () => steps.value = now!.back,
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
    builder: (_) => _PlotSeriesQuestions(projectId: projectId, seriesId: seriesId, steps: steps),
  );
}

class _PlotSeriesQuestions extends ConsumerWidget {
  const _PlotSeriesQuestions({required this.projectId, required this.seriesId, required this.steps});
  final String projectId;
  final String seriesId;
  final ValueNotifier<SeriesPlotSteps?> steps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = ref.watch(seriesPlotStartProvider(projectId));
    // Asked for with the sheet, so the shapes are in by the time they show.
    final shapes = ref.watch(seriesTemplatesProvider);
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
        child: switch (start) {
          AsyncValue(:final value?) => ValueListenableBuilder(
            valueListenable: steps,
            builder: (context, answered, _) {
              final now = answered ?? SeriesPlotSteps.of(value);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _question(switch (now.step) {
                    SeriesPlotStep.source => 'Where should it start?',
                    SeriesPlotStep.order => 'In what order do the books go?',
                    SeriesPlotStep.shape => 'Which shape?',
                    SeriesPlotStep.count => 'How many books?',
                    SeriesPlotStep.mode => 'How do you want to work it?',
                  }),
                  if (now.alone && (now.step == SeriesPlotStep.source || now.step == SeriesPlotStep.shape))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      child: UiText(
                        'This book stands alone so far. You can still plot the series it could open.',
                        step: DsText.ui,
                        color: Ds.mid,
                      ),
                    ),
                  ...switch (now.step) {
                    SeriesPlotStep.source => _sources(now),
                    SeriesPlotStep.order => [
                      SeriesBookOrder(seriesId: seriesId, onDone: () => steps.value = now.confirmOrder()),
                    ],
                    SeriesPlotStep.shape => _shapes(now, shapes),
                    SeriesPlotStep.count => [
                      BookCount(
                        count: now.planned,
                        min: now.fewest,
                        max: mostSeriesBooks,
                        onChange: (count) => steps.value = now.pickCount(count),
                        onDone: () => steps.value = now.confirmCount(),
                      ),
                    ],
                    SeriesPlotStep.mode => _modes(context, now),
                  },
                ],
              );
            },
          ),
          AsyncError(:final error) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              PageNotice("Your series wouldn't load. ${messageFor(error)}", error: true),
              GkButton(
                wide: true,
                variant: ButtonVariant.outline,
                label: 'Try again',
                onPressed: () => ref.invalidate(seriesPlotStartProvider(projectId)),
              ),
            ],
          ),
          _ => _question('Looking at your series…'),
        },
      ),
    );
  }

  Widget _question(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
    child: Text(
      text,
      style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
    ),
  );

  List<Widget> _sources(SeriesPlotSteps now) => [
    PageRow(
      icon: LucideIcons.bookOpenText,
      label: 'From the books',
      description:
          'Mara reads each book for its main plot, then shows how your series lands as a series shape, beat by beat.',
      descriptionLines: 3,
      onOpen: () => steps.value = now.pickSource(books: true),
    ),
    PageRow(
      icon: LucideIcons.shapes,
      label: 'Pick a shape',
      description: 'A trilogy, connected standalones, or your own way: blank beats under each book, yours to fill.',
      descriptionLines: 3,
      onOpen: () => steps.value = now.pickSource(books: false),
    ),
  ];

  List<Widget> _shapes(SeriesPlotSteps now, AsyncValue<List<StoryTemplate>> shapes) => [
    if (shapes.value case final list?)
      for (final template in list)
        PageRow(
          icon: LucideIcons.libraryBig,
          label: template.name,
          description: template.description,
          descriptionLines: 3,
          onOpen: () => steps.value = now.pickShape(template),
        )
    else if (shapes.hasError)
      const PageNotice("The series shapes wouldn't load. Freeform still works.", error: true)
    else
      Padding(
        padding: const EdgeInsets.all(8),
        child: UiText('Loading the series shapes…', step: DsText.ui, color: Ds.low),
      ),
    PageRow(
      icon: LucideIcons.layoutGrid,
      label: 'Freeform',
      description: 'A heading for each book and nothing under it: lay each one out your own way.',
      descriptionLines: 3,
      onOpen: () => steps.value = now.pickShape(null),
    ),
  ];

  List<Widget> _modes(BuildContext context, SeriesPlotSteps now) => [
    for (final (mode, description) in const [
      (PlotMode.outline, 'The series in prose, a heading a book and a heading a beat.'),
      (PlotMode.cards, 'The series on a board, a card a beat under each book.'),
    ])
      PageRow(
        icon: plotModeIcon(mode),
        label: plotModeLabel(mode),
        description: description,
        descriptionLines: 2,
        onOpen: () => Navigator.of(context).pop(now.choose(mode)),
      ),
  ];
}
