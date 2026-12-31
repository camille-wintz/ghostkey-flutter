import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// One line of a series sheet: a mark, a name, and what it holds.
class SeriesRow extends StatelessWidget {
  const SeriesRow({
    super.key,
    required this.mark,
    required this.name,
    required this.onPressed,
    this.label,
    this.detail,
    this.here = false,
  });
  final Widget? mark;
  final String name;

  /// What a screen reader says, when the name alone is not enough.
  final String? label;
  final String? detail;

  /// Where the book is now.
  final bool here;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label ?? name,
    builder: (context, pressed) => Container(
      constraints: const BoxConstraints(minHeight: DsGeom.row),
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: pressed ? Ds.veil : const Color(0x00000000),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Row(
        children: [
          SizedBox(width: 20, child: Center(child: mark)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(DsText.body, color: here ? Ds.accent : Ds.hi),
            ),
          ),
          if (detail case final detail?) ...[
            const SizedBox(width: 12),
            Text(detail, style: DsStyle.ui(DsText.ui, color: Ds.low)),
          ],
        ],
      ),
    ),
  );
}
