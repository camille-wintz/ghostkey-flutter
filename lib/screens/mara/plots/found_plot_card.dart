import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/plots.dart';
import '../../../ui/button.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';
import 'plot_mode_icons.dart';

/// One plot line Find saw, with the three ways to work it on the card: lay it
/// out as cards (the lit one, full width), then outline it or talk it through
/// side by side. A way already taken opens what it made — the desk's
/// `PlotCard`, at phone width.
class FoundPlotCard extends StatelessWidget {
  const FoundPlotCard({super.key, required this.line, required this.made, required this.onMake, required this.onOpen});

  final PlotCandidate line;

  /// The plots already made from this line.
  final List<Plot> made;
  final ValueChanged<PlotMode> onMake;
  final ValueChanged<Plot> onOpen;

  static const _make = {PlotMode.cards: 'Lay out as cards', PlotMode.outline: 'Outline it', PlotMode.chat: 'Talk it through'};
  static const _open = {PlotMode.cards: 'Open its cards', PlotMode.outline: 'Its outline', PlotMode.chat: 'Its chat'};

  Widget _action(PlotMode mode) {
    final plot = made.where((p) => p.mode == mode).firstOrNull;
    return GkButton(
      wide: true,
      variant: plot == null && mode == PlotMode.cards ? ButtonVariant.primary : ButtonVariant.outline,
      label: plot == null ? _make[mode]! : _open[mode]!,
      leading: Icon(plot == null ? plotModeIcon(mode) : LucideIcons.arrowUpRight, size: 16),
      onPressed: () => plot == null ? onMake(mode) : onOpen(plot),
    );
  }

  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BrandTitle(line.name, size: BrandTitleSize.compact),
        if (made.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(LucideIcons.check, size: 14, color: Ds.done),
              const SizedBox(width: 6),
              UiText('Already worked', step: DsText.ui, color: Ds.done),
            ],
          ),
        ],
        if (line.about.isNotEmpty) ...[
          const SizedBox(height: 6),
          UiText(line.about, color: Ds.soft),
        ],
        const SizedBox(height: 14),
        _action(PlotMode.cards),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _action(PlotMode.outline)),
            const SizedBox(width: 8),
            Expanded(child: _action(PlotMode.chat)),
          ],
        ),
      ],
    ),
  );
}
