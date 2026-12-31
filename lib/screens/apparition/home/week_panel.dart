import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../rewards/ledger.dart';
import '../../../rewards/providers.dart';
import '../../../ui/surface.dart';
import 'daily_target_row.dart';
import 'latest_cat.dart';
import 'week_dots.dart';
import 'word_stats.dart';

/// The desk's narrow column as one card: the newest cat at its head, the
/// week's days as dots walking toward the next, then today, the streak and
/// the week as figures, with the daily target at the foot.
class WeekPanel extends ConsumerWidget {
  const WeekPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewards = ref.watch(rewardsProvider(ledgerDays)).value;
    return Surface(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          const LatestCat(),
          if (rewards != null) ...[
            if (rewards.target != null) WeekDots(week: rewards.week),
            WordStats(rewards: rewards),
            DailyTargetRow(target: rewards.target),
          ],
        ],
      ),
    );
  }
}
