import 'package:flutter/material.dart';

import '../../../core/plan_markers.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';
import 'plan_tag.dart';

/// One chapter in the list: its number in the display face, faint, then its
/// title over its word count, and the plan's dot with its word. No rule
/// under it — the rows part by their own air. The open chapter is not this
/// row but [OpenChapterCard].
class ChapterTile extends StatelessWidget {
  const ChapterTile({
    super.key,
    required this.label,
    required this.number,
    required this.words,
    required this.nested,
    required this.onTap,
    this.marker,
    this.onLongPress,
  });

  final String label;

  /// Null for a book element (a dedication, a Part title), which takes none.
  final int? number;
  final int? words;
  final bool nested;
  final PlanMarker? marker;
  final VoidCallback onTap;

  /// The row's menu on a hold, while a search has rows out of their places
  /// and nothing lifts. Never while a move is saving: that hold was a lift.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final count = words ?? 0;
    final plan = marker;
    return Semantics(
      hint: 'Hold and drag to move',
      child: Press(
        onPressed: onTap,
        onLongPress: onLongPress,
        semanticLabel: [if (number != null) 'Chapter $number', label, ?plan?.label].join(', '),
        builder: (context, pressed) => Container(
          height: chapterRowHeight,
          padding: EdgeInsets.only(left: nested ? 28 : 16, right: 20),
          color: pressed ? Ds.veil : const Color(0x00000000),
          child: Row(
            children: [
              SizedBox(
                width: chapterNumberWidth,
                child: Text(
                  number?.toString() ?? '',
                  textAlign: TextAlign.right,
                  style: DsStyle.prose(const DsStep(24, 28), color: Ds.faint),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsStyle.ui(DsText.body, color: Ds.soft),
                    ),
                    Text(
                      count > 0 ? '${formatWords(count)} words' : 'Not started',
                      style: DsStyle.ui(const DsStep(12, 16), color: Ds.low),
                    ),
                  ],
                ),
              ),
              if (plan != null) ...[const SizedBox(width: 10), PlanTag(marker: plan)],
            ],
          ),
        ),
      ),
    );
  }
}
