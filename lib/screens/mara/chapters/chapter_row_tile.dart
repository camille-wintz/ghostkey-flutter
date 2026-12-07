import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'status_dot.dart';

/// One chapter in a Chapters list — the book's, a proposal's, or a changeset
/// laid over the book: its number, its title, a measure at the end, and what
/// it is against the book as a dot or a word.
///
/// Each row is its own step on the surface ramp, parted from the next by a
/// gap rather than a hairline; the number and title speak in the display
/// face, the measure in the app's own words.
class ChapterRowTile extends StatelessWidget {
  const ChapterRowTile({
    super.key,
    required this.title,
    required this.onTap,
    this.number,
    this.measure,
    this.dot,
    this.badge,
    this.badgeColor,
    this.nested = false,
    this.dimmed = false,
    this.tint,
  });

  final String title;
  final VoidCallback? onTap;
  final int? number;
  final String? measure;

  /// A status mark before the title.
  final Color? dot;

  /// A status word after the title ("Removed", "New"), in sentence case.
  final String? badge;
  final Color? badgeColor;

  /// Inside a part.
  final bool nested;

  /// On its way out, or skipped.
  final bool dimmed;

  /// A wash for a row the book does not have yet.
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final named = title.trim().isNotEmpty;
    final badgeTone = badgeColor ?? Ds.mid;
    return Padding(
      padding: EdgeInsets.fromLTRB(nested ? 14 : 0, 3, 0, 3),
      child: Press(
        onPressed: onTap,
        semanticLabel: [if (number != null) 'Chapter $number', named ? title : 'Untitled chapter', ?badge].join(', '),
        builder: (context, pressed) => Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: AnimatedContainer(
            duration: DsMotion.duration,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            decoration: BoxDecoration(
              color: pressed ? Ds.veilHi : (tint ?? Ds.veil),
              borderRadius: BorderRadius.circular(DsGeom.radius),
            ),
            child: Row(
              children: [
                if (dot case final dot?) ...[StatusDot(dot, glow: !dimmed), const SizedBox(width: 12)],
                if (number != null) ...[
                  SizedBox(
                    width: 28,
                    child: Text(
                      '$number',
                      textAlign: TextAlign.right,
                      style: DsStyle.prose(
                        const DsStep(22, 28),
                        color: Ds.low,
                      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    named ? title : 'Untitled chapter',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: named
                        ? DsStyle.prose(const DsStep(17, 22), color: Ds.hi, weight: FontWeight.w500)
                        : DsStyle.prose(const DsStep(17, 22), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
                  ),
                ),
                if (badge case final badge?) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: badgeTone.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(DsGeom.radiusRound),
                    ),
                    child: Text(
                      badge,
                      style: DsStyle.ui(const DsStep(12, 16), color: badgeTone, weight: FontWeight.w600),
                    ),
                  ),
                ],
                if (measure case final measure?) ...[
                  const SizedBox(width: 10),
                  Text(
                    measure,
                    style: DsStyle.ui(
                      DsText.ui,
                      color: Ds.mid,
                    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
