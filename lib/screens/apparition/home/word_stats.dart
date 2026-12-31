import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../rewards/week_stats.dart';
import '../../../server/dto/rewards.dart';
import 'soft_line.dart';

/// Today, the streak and the week toward a cat as a column of figures: each
/// large in its own ink, right-aligned so the words beside them start on one
/// line.
class WordStats extends StatelessWidget {
  const WordStats({super.key, required this.rewards});
  final Rewards rewards;

  static Color _ink(StatTone tone) => switch (tone) {
    StatTone.plain => Ds.hi,
    StatTone.quiet => Ds.low,
    StatTone.counted => Ds.attention300,
    StatTone.accent => Ds.accent400,
  };

  @override
  Widget build(BuildContext context) => Column(
    spacing: 14,
    children: [
      for (final stat in weekStats(rewards))
        MergeSemantics(
          child: Row(
            crossAxisAlignment: stat.figure == null ? CrossAxisAlignment.center : CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              SizedBox(
                width: 96,
                child: stat.figure == null
                    ? null
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          stat.figure!,
                          style: DsStyle.prose(
                            const DsStep(30, 34),
                            color: _ink(stat.tone),
                          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(child: SoftLine(stat.text)),
            ],
          ),
        ),
    ],
  );
}
