import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/wisp.dart';
import '../../../ui/text.dart';
import '../../../ui/surface.dart';

/// A note from the margin: the passage it is pinned to, in the book's own
/// italic, and the editor's note under it.
class CritiqueNoteView extends StatelessWidget {
  const CritiqueNoteView({super.key, required this.note});
  final CritiqueNote note;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Surface(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note.quote case final quote?) ...[
            Text(
              '“$quote”',
              style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
          ],
          UiText(note.note, color: Ds.ink),
        ],
      ),
    ),
  );
}
