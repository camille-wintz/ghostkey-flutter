import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/plots.dart';
import '../../ui/button.dart';
import '../../ui/choice_row.dart';
import '../../veil/arcs.dart';
import '../../veil/roster.dart';
import '../mara/plots/plot_mode_icons.dart';

/// How an arc is asked for: which book of the series to read it from, only
/// when there is more than one to choose, then the shape it lands in Mara as.
/// The desk's `BibleArcStart`.
class ArcStart extends StatelessWidget {
  const ArcStart({
    super.key,
    required this.books,
    required this.picked,
    required this.onBook,
    required this.onStart,
    required this.disabled,
  });
  final List<ArcBook> books;
  final ArcBook picked;
  final ValueChanged<ArcBook> onBook;
  final ValueChanged<PlotMode> onStart;
  final bool disabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (books.length > 1) ...[
        for (final book in books)
          ChoiceRow(
            title: book.title,
            detail: chapterCount(book.chapters),
            selected: book.projectId == picked.projectId,
            onPressed: () => onBook(book),
          ),
        const SizedBox(height: 10),
      ],
      Row(
        children: [
          for (final (i, (mode, label)) in const [
            (PlotMode.outline, 'As an outline'),
            (PlotMode.cards, 'As cards'),
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: GkButton(
                wide: true,
                label: label,
                leading: Icon(plotModeIcon(mode), size: 16, color: Ds.accent),
                disabled: disabled,
                onPressed: () => onStart(mode),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}
