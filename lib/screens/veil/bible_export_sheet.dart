import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/bible/api.dart';
import '../../ui/button.dart';
import '../../ui/choice_row.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../veil/bible_export.dart';

/// Veil's Export: the whole series' world bible as a file, in the desk's
/// three formats. The server makes the file first; then it goes to the share
/// sheet, or to a folder the author picks.
Future<void> showBibleExport(BuildContext context, String projectId) => showGkSheet<void>(
  context,
  maxHeightFraction: 0.9,
  header: SheetHeader(eyebrow: 'Export', onClose: () => Navigator.of(context).pop()),
  builder: (_) => BibleExportSheet(projectId: projectId),
);

const Map<BibleExportFormat, (String, String)> _labels = {
  BibleExportFormat.obsidian: (
    'For Obsidian',
    'A folder of notes, one a card, linked to each other — opens in Obsidian or any markdown app',
  ),
  BibleExportFormat.html: ('As a web page', 'One page with every card and its pictures, to send to anyone'),
  BibleExportFormat.pdf: ('As a PDF', 'The same page, as a PDF to print or share'),
};

class BibleExportSheet extends StatefulWidget {
  const BibleExportSheet({super.key, required this.projectId, this.export});
  final String projectId;

  /// A run to draw instead of a fresh one — a test's.
  final BibleExport? export;

  @override
  State<BibleExportSheet> createState() => _BibleExportSheetState();
}

class _BibleExportSheetState extends State<BibleExportSheet> {
  late final _export = widget.export ?? BibleExport(widget.projectId);

  @override
  void dispose() {
    _export.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: ListenableBuilder(
      listenable: _export,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiText(
            'The world bible of the whole series: every card you keep, with its pictures.',
            step: DsText.ui,
            color: Ds.low,
          ),
          const SizedBox(height: 18),
          const Eyebrow('Format'),
          const SizedBox(height: 10),
          for (final format in BibleExportFormat.values)
            ChoiceRow(
              title: _labels[format]!.$1,
              detail: _labels[format]!.$2,
              selected: format == _export.format,
              onPressed: _export.busy ? null : () => _export.pick(format),
            ),
          const SizedBox(height: 14),
          ..._doors(),
          if (_export.error case final error?) ...[
            const SizedBox(height: 8),
            UiText(error, step: DsText.ui, color: Ds.destructive),
          ],
        ],
      ),
    ),
  );

  List<Widget> _doors() {
    final busy = _export.busy;
    if (_export.file == null) {
      return [GkButton(label: 'Export', wide: true, busy: busy, onPressed: _export.make)];
    }
    return [
      GkButton(
        label: 'Share',
        wide: true,
        disabled: busy,
        leading: Icon(LucideIcons.share2, size: 16, color: Ds.accent),
        onPressed: _export.share,
      ),
      const SizedBox(height: 8),
      GkButton(
        label: 'Download',
        variant: ButtonVariant.outline,
        wide: true,
        disabled: busy,
        leading: Icon(LucideIcons.download, size: 16, color: Ds.soft),
        onPressed: _export.save,
      ),
    ];
  }
}
