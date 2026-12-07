import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/dot.dart';

/// A count with soft words beside it — "3 worth a thought" — its dot in the
/// state's hue.
class CritiqueFigure extends StatelessWidget {
  const CritiqueFigure({super.key, required this.value, required this.label, required this.color});
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Dot(color: color, size: 6),
          const SizedBox(width: 8),
          Text('$value', style: DsStyle.prose(const DsStep(32, 36))),
        ],
      ),
      const SizedBox(height: 2),
      Text(label, style: DsStyle.prose(DsText.ui, color: Ds.mid).copyWith(fontStyle: FontStyle.italic)),
    ],
  );
}
