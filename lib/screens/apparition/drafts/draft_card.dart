import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/drafts.dart';
import '../../../ui/dot.dart';
import '../../../ui/surface.dart';

/// One draft of the book. The one being written in is the lit card, and says
/// so.
class DraftCard extends StatelessWidget {
  const DraftCard({super.key, required this.draft, required this.onPressed});
  final BookDraft draft;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final detail = '${chaptersLabel(draft.chapterCount)} · ${wordsLabel(draft.wordCount)}';
    final label = [draft.name, detail, if (draft.isActive) "you're writing in this one"].join(', ');
    const padding = EdgeInsets.fromLTRB(18, 14, 12, 16);
    final child = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (draft.isActive) ...[
                Row(
                  spacing: 8,
                  children: [
                    const Dot(),
                    Flexible(
                      child: Text("You're writing in this one", style: DsStyle.ui(DsText.ui, color: Ds.accent)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              Text(
                draft.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.prose(draft.isActive ? DsText.title : const DsStep(20, 26), weight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(detail, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Icon(LucideIcons.ellipsis, size: 18, color: Ds.low),
      ],
    );
    return draft.isActive
        ? LitSurface(padding: padding, onPressed: onPressed, semanticLabel: label, child: child)
        : Surface(padding: padding, onPressed: onPressed, semanticLabel: label, child: child);
  }
}
