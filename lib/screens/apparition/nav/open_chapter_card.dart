import 'package:flutter/material.dart';

import '../../../core/dates.dart';
import '../../../core/plan_markers.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';
import 'plan_tag.dart';

/// The chapter you're in, drawn as the list's one big thing: a raised card
/// with its number lit in the accent and the same number again, giant and
/// ghosted, behind it. Same slot rules as a row — [openChapterHeight] tall,
/// held and dragged like any other.
class OpenChapterCard extends StatelessWidget {
  const OpenChapterCard({
    super.key,
    required this.label,
    required this.number,
    required this.words,
    required this.updatedAt,
    required this.nested,
    required this.onTap,
    this.marker,
    this.onLongPress,
  });

  final String label;
  final int? number;
  final int? words;
  final String updatedAt;
  final bool nested;
  final PlanMarker? marker;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final count = words ?? 0;
    final plan = marker;
    final edited = relativeTime(updatedAt);
    final wordLine = count > 0 ? '${formatWords(count)} words' : 'Not started';
    return SizedBox(
      height: openChapterHeight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(nested ? 24 : 12, 4, 12, 4),
        child: Semantics(
          selected: true,
          hint: 'Hold and drag to move',
          child: Press(
            onPressed: onTap,
            onLongPress: onLongPress,
            semanticLabel: [if (number != null) 'Chapter $number', label, 'open', ?plan?.label].join(', '),
            builder: (context, pressed) => AnimatedContainer(
              duration: DsMotion.duration,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: pressed ? Ds.raiseLit : Ds.raise,
                borderRadius: BorderRadius.circular(DsGeom.radius),
              ),
              child: Stack(
                children: [
                  // The corner bloom: light the card gives off, under its words.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.topRight,
                          radius: 1.4,
                          colors: [Ds.accentMix(pressed ? 22 : 16), Ds.accentMix(0)],
                          stops: const [0, 0.6],
                        ),
                      ),
                    ),
                  ),
                  if (number != null)
                    Positioned(
                      right: -6,
                      top: -26,
                      child: Text('$number', style: DsStyle.prose(const DsStep(112, 112), color: Ds.veilHi)),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 16, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: chapterNumberWidth,
                          child: Text(
                            number?.toString() ?? '',
                            textAlign: TextAlign.right,
                            style: DsStyle.prose(
                              const DsStep(28, 30),
                              color: Ds.accent,
                            ).copyWith(shadows: [Shadow(color: Ds.accentMix(55), blurRadius: 18)]),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                edited.isEmpty ? 'Where you are now' : 'Last written $edited',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DsStyle.prose(
                                  const DsStep(14, 20),
                                  color: Ds.mid,
                                ).copyWith(fontStyle: FontStyle.italic),
                              ),
                              const SizedBox(height: 6),
                              plan == null
                                  ? Text(wordLine, style: DsStyle.ui(const DsStep(12, 16), color: Ds.low))
                                  : Row(
                                      children: [
                                        PlanTag(marker: plan, leading: true),
                                        Text(' · $wordLine', style: DsStyle.ui(const DsStep(12, 16), color: Ds.low)),
                                      ],
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
