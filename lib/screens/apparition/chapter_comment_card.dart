import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/wisp.dart';
import '../../ui/dot.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../wisp/critique.dart';

/// One critique comment: what it reads for, the passage it is pinned to, and
/// the note. Tapping one whose passage is still in the chapter goes there.
class ChapterCommentCard extends StatelessWidget {
  const ChapterCommentCard({super.key, required this.note, required this.onFind});
  final CritiqueNote note;

  /// Null when there is no passage to go to: the note is on the whole chapter,
  /// or its passage is gone.
  final VoidCallback? onFind;

  @override
  Widget build(BuildContext context) {
    final quote = note.quote;
    return Surface(
      onPressed: onFind,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Dot(),
              const SizedBox(width: 8),
              Expanded(child: Eyebrow(focusShort(note.focus), color: Ds.accent300)),
            ],
          ),
          const SizedBox(height: 8),
          if (quote != null) ...[
            Text(
              '“$quote”',
              style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
          ],
          UiText(note.note, color: Ds.ink),
          const SizedBox(height: 10),
          if (onFind != null)
            UiText('Go to the passage', step: DsText.ui, color: Ds.accent300, weight: FontWeight.w600)
          else
            UiText(
              quote == null ? 'On the chapter as a whole' : "This passage isn't in the chapter any more.",
              step: DsText.ui,
              color: Ds.mid,
            ),
        ],
      ),
    );
  }
}
