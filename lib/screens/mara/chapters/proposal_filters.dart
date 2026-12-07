import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../mara/proposal.dart';
import '../../../ui/press.dart';
import 'status_colors.dart';
import 'status_dot.dart';

/// What the proposal is made of, as the way to look at one part of it — and,
/// when chapters were dropped this visit, the way to put them back.
class ProposalFilters extends StatelessWidget {
  const ProposalFilters({
    super.key,
    required this.filters,
    required this.active,
    required this.onSelect,
    required this.dropped,
    required this.onRestore,
  });
  final List<StatusFilter> filters;
  final ChapterStatus? active;
  final ValueChanged<ChapterStatus?> onSelect;
  final int dropped;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in filters) ...[
                _Chip(
                  label: f.status?.label ?? 'All',
                  count: f.count,
                  dot: f.status == null ? null : statusColor(f.status!),
                  selected: f.status == active,
                  onPressed: () => onSelect(f.status),
                ),
                const SizedBox(width: 8),
              ],
              if (dropped > 0)
                Press(
                  onPressed: onRestore,
                  semanticLabel: 'Restore $dropped dropped',
                  builder: (context, pressed) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Row(
                      children: [
                        Icon(LucideIcons.undo2, size: 13, color: pressed ? Ds.accent : Ds.low),
                        const SizedBox(width: 6),
                        Text('$dropped dropped · restore', style: DsStyle.ui(DsText.ui, color: pressed ? Ds.accent : Ds.mid)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.count, required this.dot, required this.selected, required this.onPressed});
  final String label;
  final int count;
  final Color? dot;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Press(
        onPressed: onPressed,
        semanticLabel: '$label, $count${selected ? ', showing' : ''}',
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          height: DsGeom.ctl,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? Ds.accentMix(16) : (pressed ? Ds.raise : Ds.surf),
            borderRadius: BorderRadius.circular(DsGeom.radius),
            boxShadow: selected ? [BoxShadow(color: Ds.accentMix(28), blurRadius: 14)] : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot case final dot?) ...[
                StatusDot(dot, size: 6),
                const SizedBox(width: 7),
              ],
              Text(label, style: DsStyle.ui(DsText.ui, color: selected ? Ds.accent200 : Ds.soft)),
              const SizedBox(width: 6),
              Text('$count', style: DsStyle.ui(DsText.ui, color: selected ? Ds.accent300 : Ds.low)),
            ],
          ),
        ),
      );
}
