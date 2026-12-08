import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/add_button.dart';
import 'nav_extents.dart';

/// A section heading in the system's eyebrow, an italic reading beside it
/// ("11 of 24 done"), and the one thing the section can be given: another of
/// whatever it lists. No band and no rule — it sits on the page, opaque only
/// so the rows it is pinned over scroll under it.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.label, this.reading, this.onAdd});
  final String label;
  final String? reading;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Container(
    height: sectionHeaderHeight,
    color: Ds.void_,
    padding: const EdgeInsets.only(left: 20, right: 13, top: 8),
    child: Row(
      children: [
        Text(label.toUpperCase(), style: DsStyle.eyebrow()),
        if (reading case final reading?) ...[
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              reading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.prose(const DsStep(14, 18), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
        const Spacer(),
        if (onAdd != null)
          AddButton(semanticLabel: 'New ${label.toLowerCase().replaceAll(RegExp(r's$'), '')}', onPressed: onAdd!),
      ],
    ),
  );
}
