import 'package:flutter/material.dart';

import '../../../core/dates.dart';
import '../../../ds/tokens.dart';
import '../../../snippets/placed_snippet.dart';
import '../../../ui/button.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import 'ribbon_mark.dart';

/// The newest snippet, large: the line itself is the picture, with its ribbon
/// ghosted behind it as the last chapter's number is behind its card.
class SnippetLead extends StatelessWidget {
  const SnippetLead({super.key, required this.placed, required this.onOpen});
  final PlacedSnippet placed;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onOpen,
    semanticLabel: '“${placed.snippet.quote}” Open in the chapter',
    builder: (context, pressed) => ExcludeSemantics(
      child: AnimatedContainer(
        duration: DsMotion.duration,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.4,
            stops: const [0, 0.6],
            colors: [Ds.attentionMix(pressed ? 22 : 14), pressed ? Ds.cardWashHi : Ds.cardWash],
          ),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Stack(
          children: [
            Positioned(top: -8, right: 28, child: RibbonMark(height: 170, color: Ds.attentionMix(6), glow: false)),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 10,
                    children: [
                      const RibbonMark(height: 18),
                      Expanded(child: Eyebrow('Kept ${relativeTime(placed.snippet.createdAt)}')),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '“${placed.snippet.quote}”',
                    maxLines: 7,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.prose(const DsStep(24, 33)).copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Ch. ${placed.position} · ${placed.chapter.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(DsText.ui, color: Ds.low),
                  ),
                  const SizedBox(height: 18),
                  // The whole card is the button; this only wears its clothes.
                  IgnorePointer(
                    child: IntrinsicWidth(
                      child: GkButton(label: 'Open in the chapter', variant: ButtonVariant.outline, onPressed: () {}),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
