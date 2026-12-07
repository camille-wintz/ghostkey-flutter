import 'package:flutter/material.dart';

import '../../../server/dto/plots.dart';
import '../../../ui/page_row.dart';
import 'plot_mode_icons.dart';

/// The three ways to work a plot, as a sheet's rows. [fromBook] words them
/// for a line Find read off the book; otherwise for a plot started by hand.
class PlotModeRows extends StatelessWidget {
  const PlotModeRows({super.key, required this.fromBook, required this.onPick});
  final bool fromBook;
  final ValueChanged<PlotMode> onPick;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      PageRow(
        icon: plotModeIcon(PlotMode.outline),
        label: 'Outline',
        description: fromBook
            ? 'The line in prose, read off your book — yours to rewrite.'
            : 'The plot in your own words, then broken into chapters.',
        descriptionLines: 2,
        onOpen: () => onPick(PlotMode.outline),
      ),
      PageRow(
        icon: plotModeIcon(PlotMode.cards),
        label: 'Cards',
        description: fromBook
            ? 'Its beats on a board, laid out from your book.'
            : 'Beats on a board, on a story structure or from nothing.',
        descriptionLines: 2,
        onOpen: () => onPick(PlotMode.cards),
      ),
      PageRow(
        icon: plotModeIcon(PlotMode.chat),
        label: 'Talk it through',
        description: 'Plot it with PhantomMemory, question by question.',
        descriptionLines: 2,
        onOpen: () => onPick(PlotMode.chat),
      ),
    ],
  );
}
