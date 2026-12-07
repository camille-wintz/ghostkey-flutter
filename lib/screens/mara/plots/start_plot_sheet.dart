import 'package:flutter/material.dart';

import '../../../server/dto/plots.dart';
import '../../../ui/field.dart';
import '../../../ui/sheet.dart';
import 'plot_mode_rows.dart';

/// Start a plot by hand: its name, if the author has one, then the mode.
/// Null when the sheet was closed.
Future<({PlotMode mode, String name})?> showStartPlotSheet(BuildContext context) =>
    showGkSheet<({PlotMode mode, String name})>(
      context,
      header: SheetHeader(eyebrow: 'Start a plot', onClose: () => Navigator.of(context).pop()),
      builder: (sheet) => const _StartPlotForm(),
    );

class _StartPlotForm extends StatefulWidget {
  const _StartPlotForm();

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
        ],
      ),
    ),
  );
}
