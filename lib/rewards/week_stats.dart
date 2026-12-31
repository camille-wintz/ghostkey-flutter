import '../core/words.dart';
import '../server/dto/rewards.dart';
import 'ledger.dart';

/// Which ink a reading's figure takes.
enum StatTone { plain, quiet, counted, accent }

/// One line of the week's column: a figure and the words beside it. A line
/// that is all words has no figure.
typedef WeekStat = ({String? figure, String text, StatTone tone});

/// Today, the streak, and — once a daily target is set — the week's ticked
/// days and what is left for its cat. Before a target the last line is the
/// invitation to set one. Mirrors the desk's `weekStats.ts`.
List<WeekStat> weekStats(Rewards rewards) {
  final streak = currentStreak(rewards.days);
  final week = rewards.week;
  return [
    (figure: formatWords(rewards.writtenToday), text: 'today', tone: StatTone.plain),
    streak > 0
        ? (figure: '$streak', text: streak == 1 ? 'day running' : 'days running', tone: StatTone.plain)
        : (figure: '—', text: 'no streak yet', tone: StatTone.quiet),
    if (rewards.target == null)
      (
        figure: null,
        text: rewards.catsEarned == 0
            ? 'Set a daily target — reach it once for your first cat'
            : 'Set a daily target to start collecting cats',
        tone: StatTone.plain,
      )
    else ...[
      (figure: '${week.ticked} of ${week.required}', text: 'days this week', tone: StatTone.counted),
      week.catEarned
          ? (figure: null, text: "This week's cat is yours", tone: StatTone.plain)
          : (figure: '${week.required - week.ticked}', text: 'more for a cat', tone: StatTone.accent),
    ],
  ];
}
