import 'package:flutter/material.dart';

import '../../../server/dto/plots.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import 'plot_mode_rows.dart';

/// How to work a found line: its mode, or back to the list (`mode: null`).
/// Null when the sheet was closed.
Future<({PlotMode? mode})?> showPlotModeSheet(BuildContext context, PlotCandidate line) =>
    showGkSheet<({PlotMode? mode})>(
      context,
      header: SheetHeader(
        eyebrow: 'How do you want to work it?',
        onBack: () => Navigator.of(context).pop((mode: null)),
        onClose: () => Navigator.of(context).pop(),
      ),
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // The line's name in full: an eyebrow is one line, and names run long.
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: BrandTitle(line.name, size: BrandTitleSize.chrome),
            ),
            PlotModeRows(fromBook: true, onPick: (mode) => Navigator.of(sheet).pop((mode: mode))),
          ],
        ),
      ),
    );
