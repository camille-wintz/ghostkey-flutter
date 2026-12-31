import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../mara/plot_shape.dart';
import '../../../server/dto/plan.dart';
import '../../../server/dto/plots.dart';
import '../../../ui/button.dart';
import '../../../ui/strip_card.dart';
import '../../../ui/text.dart';
import 'plot_string_painter.dart';

/// The book's plots, in the author's order, each a card to open or to hold for
/// its menu; a new one by hand or found in the book at the foot.
class PlotsList extends StatelessWidget {
  const PlotsList({
    super.key,
    required this.plots,
    required this.boards,
    required this.structures,
    required this.onOpen,
    required this.onHold,
    required this.onNew,
    required this.findLabel,
    required this.found,
    required this.onFind,
    required this.onRefresh,
    this.status = const [],
  });
  final List<Plot> plots;

  /// What a cards plot's shape is read from; empty until they are here.
  final List<StoryMap> boards;
  final List<StoryTemplate> structures;
  final ValueChanged<Plot> onOpen;
  final ValueChanged<Plot> onHold;
  final VoidCallback onNew;

  /// What Find is called now: it is also the way back to what it found.
  final String findLabel;

  /// A found list is waiting.
  final bool found;

  /// Null while Mara is reading or writing, or the book is too short for it.
  final VoidCallback? onFind;
  final Future<void> Function() onRefresh;

  /// How a run is going, why one stopped, or what waits on the author.
  final List<Widget> status;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: RefreshIndicator(
          color: Ds.accent,
          backgroundColor: Ds.panel,
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const BrandTitle('Plots', size: BrandTitleSize.hero),
              const SizedBox(height: 4),
              Text(
                'The shape your story takes',
                style: DsStyle.prose(const DsStep(17, 24), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
              if (status.isNotEmpty) const SizedBox(height: 12),
              ...status,
              const SizedBox(height: 16),
              for (final (i, plot) in plots.indexed)
                Padding(
                  key: ValueKey(plot.id),
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                  child: _card(plot, Ds.track(i)),
                ),
            ],
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: GkButton(
                label: 'New plot',
                wide: true,
                lit: true,
                leading: const Icon(LucideIcons.plus, size: 18),
                onPressed: onNew,
              ),
            ),
            Expanded(
              child: GkButton(
                label: findLabel,
                wide: true,
                variant: ButtonVariant.outline,
                leading: Icon(found ? LucideIcons.listChecks : LucideIcons.search, size: 18),
                disabled: onFind == null,
                onPressed: onFind,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _card(Plot plot, Color hue) {
    final board = plot.storyMapId == null ? null : boards.where((b) => b.id == plot.storyMapId).firstOrNull;
    final structure = structures.where((s) => s.id == board?.templateId).firstOrNull;
    final shape = board == null ? PlotShape.empty : plotShape(board, structure);
    return StripCard(
      strip: PlotStringPainter(shape: shape, hue: hue),
      name: plot.title,
      fact: plotFact(plot, board: board, structure: structure, shape: shape),
      open: shape.open == 0 ? null : '${shape.open} to fill',
      colour: hue,
      ring: PlotStringPainter.ring,
      onOpen: () => onOpen(plot),
      onHold: () => onHold(plot),
    );
  }
}
