import 'package:flutter/material.dart';

import '../../../core/dates.dart';
import '../../../ds/tokens.dart';
import '../../../snippets/placed_snippet.dart';
import '../../../ui/surface.dart';
import 'ribbon_mark.dart';

/// One kept line as a quiet door: the quote, then where and when it was kept.
class SnippetRow extends StatelessWidget {
  const SnippetRow({super.key, required this.placed, required this.onOpen});
  final PlacedSnippet placed;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Surface(
    onPressed: onOpen,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        const Padding(padding: EdgeInsets.only(top: 6), child: RibbonMark(height: 15)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(
                '“${placed.snippet.quote}”',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.prose(const DsStep(18, 26), color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
              ),
              Text(
                'Ch. ${placed.position} · ${placed.chapter.label} · ${relativeTime(placed.snippet.createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.ui, color: Ds.low),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
