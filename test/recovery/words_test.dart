import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/recovery/words.dart';

void main() {
  test('a moment is said to the minute, by the day it was', () {
    final now = DateTime(2026, 12, 30, 18);
    String at(DateTime d) => savedMoment(d.toUtc().toIso8601String(), now: now);
    expect(at(DateTime(2026, 12, 30, 14, 5)), 'Today, 14:05');
    expect(at(DateTime(2026, 12, 29, 9, 12)), 'Yesterday, 9:12');
    expect(at(DateTime(2026, 12, 3, 23, 59)), 'Dec 3, 23:59');
    expect(at(DateTime(2025, 12, 30, 8)), 'Dec 30 2025, 8:00');
    expect(savedMoment('nonsense'), '');
  });

  test('a length is held against the page', () {
    expect(againstNow(2400, 2710), '310 fewer than now');
    expect(againstNow(2710, 2400), '310 more than now');
    expect(againstNow(5, 5), 'as long as now');
  });

  test('a version is known by its first words, without its marks', () {
    expect(openingWords('# One\n\n*Rain* fell.'), 'One Rain fell.');
  });
}
