import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../mara/plots.dart';
import '../../../server/dto/plots.dart';
import '../../../ui/page_row.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'plot_mode_icons.dart';

/// What the author did on the found list: picked a line, or asked to find
/// again. Null when the sheet was closed.
typedef FoundPlotsAnswer = ({PlotCandidate? pick, bool refind});

/// The plot lines Find saw, by kind of line, each a row that asks how to work
/// it — the desk's library as a sheet. A line already worked shows the mark
/// of what it became, and can be worked another way. [canRefind] offers
/// finding again, which replaces the list.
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
          for (final line in plotLines)
            if (candidates.where((c) => c.line == line).toList() case final here when here.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(8, 10, 8, 4), child: Eyebrow(plotLineLabel(line))),
              for (final c in here)
                PageRow(
                  icon: plotModeIcon(madeFrom(c, plots).firstOrNull?.mode ?? PlotMode.outline),
                  label: c.name,
                  description: c.about,
                  descriptionLines: 3,
                  onOpen: () => Navigator.of(sheet).pop((pick: c, refind: false)),
                ),
            ],
          if (canRefind) ...[
            const SizedBox(height: 12),
            PageRow(
              icon: LucideIcons.refreshCw,
              label: 'Find plot',
              description: 'Read the book for its plot lines again — this list is replaced',
              descriptionLines: 3,
              onOpen: () => Navigator.of(sheet).pop((pick: null, refind: true)),
            ),
          ],
        ],
      ),
    ),
  ),
);
