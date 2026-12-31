import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/rewards/week_stats.dart';
import 'package:ghostkey/server/dto/rewards.dart';

Rewards rewards({int? target = 500, int ticked = 2, bool catEarned = false, int cats = 1, List<int> days = const []}) =>
    Rewards(
      target: target,
      writtenToday: days.lastOrNull ?? 0,
      days: [
        for (final (i, written) in days.indexed) WordStatsDay(day: '2026-09-0${i + 1}', total: 0, written: written),
      ],
      metDays: const [],
      week: RewardWeek(start: '2026-08-31', ticked: ticked, required: 5, catEarned: catEarned),
      catsEarned: cats,
    );

List<String> lines(Rewards r) => [
  for (final s in weekStats(r)) [?s.figure, s.text].join(' '),
];

void main() {
  test('today, the streak, the week and what is left for its cat', () {
    expect(lines(rewards(days: [0, 40, 1200])), [
      '1 200 today',
      '2 days running',
      '2 of 5 days this week',
      '3 more for a cat',
    ]);
  });

  test('one day, and none', () {
    expect(lines(rewards(days: [0, 40]))[1], '1 day running');
    expect(lines(rewards())[1], '— no streak yet');
  });

  test('a week whose cat is earned says so', () {
    expect(lines(rewards(ticked: 5, catEarned: true)).last, "This week's cat is yours");
  });

  test('with no target the last line invites one, and the first cat is a day away', () {
    expect(lines(rewards(target: null, cats: 0)).last, 'Set a daily target — reach it once for your first cat');
    expect(lines(rewards(target: null)).last, 'Set a daily target to start collecting cats');
    expect(lines(rewards(target: null)), hasLength(3));
  });
}
