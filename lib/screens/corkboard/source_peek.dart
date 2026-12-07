import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/source_words.dart';
import '../../ds/tokens.dart';
import '../../server/dto/corkboard.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';

/// On a drawn research board, the picked note's source: where it came from,
/// the page to read, and Ask.
class SourcePeek extends StatelessWidget {
  const SourcePeek({super.key, required this.source, required this.onRead, required this.onAsk});
  final ResearchSource source;
  final VoidCallback onRead;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Container(
        color: Ds.panel.withValues(alpha: 0.82),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Eyebrow('Where this came from'),
            const SizedBox(height: 4),
            Text(
              source.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
            ),
            Text('${sourceKindLabel(source.kind)} · ${source.site}', style: DsStyle.ui(DsText.ui, color: Ds.low)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GkButton(label: 'Read it', variant: ButtonVariant.outline, wide: true, onPressed: onRead),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GkButton(
                    label: 'Ask about it',
                    wide: true,
                    leading: Icon(LucideIcons.messageCircle, size: 16, color: Ds.hi),
                    onPressed: onAsk,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
