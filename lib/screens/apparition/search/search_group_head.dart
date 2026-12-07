import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../search/book_search.dart';

/// A document's name over its passages, with how many matches it holds.
class SearchGroupHead extends StatelessWidget {
  const SearchGroupHead({super.key, required this.group, required this.showCount});
  final SearchGroup group;
  final bool showCount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            group.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DsStyle.prose(const DsStep(17, 22), color: Ds.hi),
          ),
        ),
        if (group.isNote || showCount) const SizedBox(width: 12),
        if (group.isNote) Text('NOTE', style: DsStyle.eyebrow(color: Ds.faint)),
        if (group.isNote && showCount) const SizedBox(width: 10),
        if (showCount)
          Text(
            '${group.matchCount}',
            style: DsStyle.eyebrow(color: Ds.low).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
      ],
    ),
  );
}
