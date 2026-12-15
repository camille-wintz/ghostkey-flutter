import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../mara/plots.dart';
import '../../../server/dto/plots.dart';
import '../../../ui/page_row.dart';
import 'found_plot_card.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'plot_mode_icons.dart';

/// What the author did on the found list: worked a line in a mode, opened a
/// plot already made from one, or asked to find again. Null when the sheet
/// was closed.
typedef FoundPlotsAnswer = ({PlotCandidate? pick, PlotMode? mode, Plot? open, bool refind});

/// The plot lines Find saw, by kind of line, each a card with its three ways
/// to work it — the desk's library as a sheet. A way already taken opens what
/// it made. [canRefind] offers finding again, which replaces the list.
Future<FoundPlotsAnswer?> showFoundPlotsSheet(
  BuildContext context, {
  required List<PlotCandidate> candidates,
  required List<Plot> plots,
  required bool canRefind,
}) => showGkSheet<FoundPlotsAnswer>(
  context,
  header: SheetHeader(eyebrow: 'The plot lines in your book', onClose: () => Navigator.of(context).pop()),
  builder: (sheet) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 0, 8, 4),
            child: UiText('Choose a line and how you\'d like to work it.'),
          ),
          for (final line in plotLines)
            if (candidates.where((c) => c.line == line).toList() case final here when here.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(8, 10, 8, 4), child: Eyebrow(plotLineLabel(line))),
              for (final c in here)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FoundPlotCard(
                    line: c,
                    made: madeFrom(c, plots),
                    onMake: (mode) => Navigator.of(sheet).pop((pick: c, mode: mode, open: null, refind: false)),
                    onOpen: (plot) => Navigator.of(sheet).pop((pick: null, mode: null, open: plot, refind: false)),
                  ),
                ),
            ],
          if (canRefind) ...[
            const SizedBox(height: 12),
            PageRow(
              icon: LucideIcons.refreshCw,
              label: 'Find plot',
              description: 'Read the book for its plot lines again — this list is replaced',
              descriptionLines: 3,
              onOpen: () => Navigator.of(sheet).pop((pick: null, mode: null, open: null, refind: true)),
            ),
          ],
        ],
      ),
    ),
  ),
);
