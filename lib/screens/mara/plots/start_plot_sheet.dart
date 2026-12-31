import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../server/dto/plots.dart';
import '../../../ui/field.dart';
import '../../../ui/page_row.dart';
import '../../../ui/sheet.dart';
import 'plot_mode_rows.dart';

/// What the author picked: the way to work a new plot, or with no `mode` the
/// plot of the whole series, which asks its own questions.
typedef StartedPlot = ({PlotMode? mode, String name});

/// A new plot by hand: its name, if the author has one, then the mode; or the
/// whole series', when [series] is offered. Null when the sheet was closed.
Future<StartedPlot?> showStartPlotSheet(BuildContext context, {required bool series}) => showGkSheet<StartedPlot>(
  context,
  header: SheetHeader(eyebrow: 'New plot', onClose: () => Navigator.of(context).pop()),
  builder: (sheet) => _StartPlotForm(series: series),
);

class _StartPlotForm extends StatefulWidget {
  const _StartPlotForm({required this.series});
  final bool series;

  @override
  State<_StartPlotForm> createState() => _StartPlotFormState();
}

class _StartPlotFormState extends State<_StartPlotForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: GkField(
              controller: _name,
              placeholder: 'What it\'s about — "The main plot", "Mara and Teodor"…',
              maxLength: 120,
              textInputAction: TextInputAction.done,
            ),
          ),
          PlotModeRows(
            fromBook: false,
            onPick: (mode) => Navigator.of(context).pop((mode: mode, name: _name.text.trim())),
          ),
          if (widget.series)
            PageRow(
              icon: LucideIcons.libraryBig,
              label: 'Plot your series',
              description: 'The story across your books, as an outline or on a board.',
              descriptionLines: 2,
              onOpen: () => Navigator.of(context).pop((mode: null, name: '')),
            ),
        ],
      ),
    ),
  );
}
