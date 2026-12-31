import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';

/// The way from the chapter's sheet to what its critique says in the margins.
class ChapterCommentsDoor extends StatelessWidget {
  const ChapterCommentsDoor({super.key, required this.count, required this.onOpen});
  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => LitSurface(
    onPressed: onOpen,
    semanticLabel: 'Show comments',
    padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandTitle('Comments', size: BrandTitleSize.chrome),
              const SizedBox(height: 2),
              Text(switch (count) {
                0 => 'No notes in the margins.',
                1 => 'One note from the critique',
                _ => '$count notes from the critique',
              }, style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Icon(LucideIcons.chevronRight, size: 20, color: Ds.accent300),
      ],
    ),
  );
}
