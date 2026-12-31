import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/glossary.dart';
import '../../../ui/surface.dart';

/// One word as a dictionary entry: the word, what it means beside it, the
/// note under. With [onOpen] it opens for editing.
class WordRow extends StatelessWidget {
  const WordRow({super.key, required this.word, this.onOpen});
  final GlossaryWord word;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    onPressed: onOpen,
    semanticLabel: onOpen == null ? null : 'Edit ${word.word}',
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(word.word, style: DsStyle.prose(DsText.prose).copyWith(fontStyle: FontStyle.italic)),
                  if (word.meaning.isNotEmpty) Text(word.meaning, style: DsStyle.ui(DsText.body, color: Ds.ink)),
                ],
              ),
              if (word.note.isNotEmpty)
                Text(
                  word.note,
                  style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ),
        if (onOpen != null) ...[const SizedBox(width: 12), Icon(LucideIcons.pencil, size: 13, color: Ds.faint)],
      ],
    ),
  );
}
