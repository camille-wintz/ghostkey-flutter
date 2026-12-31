import 'package:flutter/material.dart';

import '../../../core/plan_markers.dart';
import '../../../ds/tokens.dart';
import '../../../ui/dot.dart';
import '../../../ui/press.dart';

/// What the list's dots mean, with how many chapters carry each — and a
/// press on one keeps only those. It scrolls sideways when they don't fit.
class PlanKeys extends StatelessWidget {
  const PlanKeys({super.key, required this.tallies, required this.current, required this.onToggle});
  final List<PlanTally> tallies;

  /// The one kept, or null for the whole book.
  final PlanTally? current;
  final ValueChanged<PlanTally> onToggle;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        children: [
          for (final tally in tallies)
            _Key(
              color: tally.marker.color,
              label: tally.marker.kind?.shortLabel ?? tally.marker.label,
              count: tally.count,
              on: tally.marker.kind == current?.marker.kind && current != null,
              onPressed: () => onToggle(tally),
            ),
        ],
      ),
    ),
  );
}

class _Key extends StatelessWidget {
  const _Key({
    required this.color,
    required this.label,
    required this.count,
    required this.on,
    required this.onPressed,
  });
  final Color color;
  final String label;
  final int count;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: on,
    child: Press(
      onPressed: onPressed,
      semanticLabel: 'Only $label, $count',
      builder: (context, pressed) {
        final style = DsStyle.ui(DsText.ui, color: on ? Ds.hi : Ds.low);
        return SizedBox(
          height: DsGeom.row,
          child: Center(
            child: AnimatedContainer(
              duration: DsMotion.duration,
              height: DsGeom.ctl,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: on ? Ds.raise : (pressed ? Ds.veil : Ds.accentMix(0)),
                borderRadius: BorderRadius.circular(DsGeom.radius),
              ),
              child: Row(
                children: [
                  Dot(color: color, size: 6),
                  const SizedBox(width: 6),
                  Text(label, style: style),
                  const SizedBox(width: 6),
                  Text('$count', style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
