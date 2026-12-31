import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/plots.dart';
import '../../ui/button.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/arcs.dart';
import '../mara/open_plot.dart';
import 'arc_card.dart';

/// The arcs read from one book of the series, under its name, which folds them
/// away. Mara opens on the book in hand, so another book's arc is read here
/// and says where it is changed. The desk's `BibleArcBook`.
class ArcBookSection extends ConsumerWidget {
  const ArcBookSection({
    super.key,
    required this.group,
    required this.here,
    required this.folded,
    required this.onToggle,
  });
  final ArcGroup group;

  /// The book is the one that is open.
  final bool here;
  final bool folded;
  final VoidCallback onToggle;

  Future<void> _open(BuildContext context, WidgetRef ref, Plot arc) async {
    await openPlot(context, ref, arc);
    if (context.mounted) refreshArc(ref, arcKey(group.book.projectId, arc));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = group.book.title.isEmpty ? 'This book' : group.book.title;
    final count = group.arcs.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: !folded,
          child: Press(
            onPressed: onToggle,
            semanticLabel: title,
            builder: (context, pressed) => SizedBox(
              height: DsGeom.row,
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: folded ? -0.25 : 0,
                    duration: DsMotion.duration,
                    child: Icon(LucideIcons.chevronDown, size: 16, color: pressed ? Ds.hi : Ds.low),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: ExcludeSemantics(child: Eyebrow(title, color: pressed ? Ds.hi : null))),
                  if (folded && count > 1) ...[
                    const SizedBox(width: 8),
                    UiText('$count arcs', step: DsText.ui, color: Ds.low),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!folded)
          for (final (i, arc) in group.arcs.indexed) ...[
            if (i > 0) const SizedBox(height: 20),
            ArcCard(key: ValueKey(arc.id), projectId: group.book.projectId, plot: arc),
            const SizedBox(height: 12),
            if (here)
              Align(
                alignment: Alignment.centerLeft,
                child: GkButton(
                  label: 'Open in Mara',
                  variant: ButtonVariant.outline,
                  onPressed: () => _open(context, ref, arc),
                ),
              )
            else
              UiText('Open $title to change this arc in Mara.', step: DsText.ui, color: Ds.low),
          ],
      ],
    );
  }
}
