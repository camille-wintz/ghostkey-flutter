import 'package:flutter/material.dart';

import '../../../core/plan_markers.dart';
import '../../../ds/tokens.dart';

/// A plan dot, lit in its own colour, with what it means beside it — the
/// colour never carries the meaning alone.
class PlanTag extends StatelessWidget {
  const PlanTag({super.key, required this.marker, this.leading = false});
  final PlanMarker marker;

  /// Dot before the word (inside the open card) rather than after it.
  final bool leading;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: marker.color,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: marker.color.withValues(alpha: 0.75), blurRadius: 6)],
      ),
    );
    final word = Text(marker.label, style: DsStyle.ui(const DsStep(12, 16), color: Ds.low));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: leading ? [dot, const SizedBox(width: 7), word] : [word, const SizedBox(width: 7), dot],
    );
  }
}
