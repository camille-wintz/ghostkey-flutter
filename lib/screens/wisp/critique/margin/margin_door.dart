import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../ds/tokens.dart';
import '../../../../ui/surface.dart';
import '../../../../ui/text.dart';

/// The way from a critique into the pages it read, its notes on them.
class MarginDoor extends StatelessWidget {
  const MarginDoor({super.key, required this.wholeBook, required this.count, required this.onOpen});
  final bool wholeBook;
  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final title = "Read the ${wholeBook ? 'book' : 'chapter'} with the editor's notes";
    return LitSurface(
      onPressed: onOpen,
      semanticLabel: title,
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('In the margin', color: Ds.accent300),
                const SizedBox(height: 8),
                BrandTitle(title, size: BrandTitleSize.chrome),
                const SizedBox(height: 4),
                Text(
                  count == 1
                      ? "One note, beside the passage it's about."
                      : "$count notes, beside the passages they're about.",
                  style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(LucideIcons.chevronRight, size: 22, color: Ds.accent300),
        ],
      ),
    );
  }
}
