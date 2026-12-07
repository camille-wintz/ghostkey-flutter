import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';

void main() {
  test('1 Jan of year 1 is minute zero', () {
    expect(fromParts(year: 1), 0);
    expect(toParts(0), (year: 1, month: 1, day: 1, hour: 0, minute: 0));
  });

  test('parts round-trip across leap days and negative years', () {
    for (final p in [
      (year: 2024, month: 2, day: 29, hour: 13, minute: 7),
      (year: 1900, month: 3, day: 1, hour: 0, minute: 0),
      (year: -44, month: 3, day: 15, hour: 11, minute: 30),
      (year: 1, month: 12, day: 31, hour: 23, minute: 59),
    ]) {
      final at = fromParts(year: p.year, month: p.month, day: p.day, hour: p.hour, minute: p.minute);
      expect(toParts(at), p);
    }
    expect(daysInMonth(2024, 2), 29);
    expect(daysInMonth(1900, 2), 28);
  });

  test('formatDate reads at each precision', () {
    final at = fromParts(year: 1888, month: 9, day: 3, hour: 9, minute: 5);
    expect(formatDate(at, Precision.year), '1888');
    expect(formatDate(at, Precision.day), '3 September 1888');
    expect(formatDate(at, Precision.minute), '3 September 1888, 09:05');
    expect(formatDate(fromParts(year: 312, month: 5), Precision.month), 'May, year 312');
  });

  test('ticks are ascending, in range and spaced', () {
    final from = fromParts(year: 1880);
    final to = fromParts(year: 1890);
    final marks = ticks(from, to, 365.0 * minutesPerDay);
    expect(marks, isNotEmpty);
    for (var i = 1; i < marks.length; i++) {
      expect(marks[i].at, greaterThan(marks[i - 1].at));
    }
    expect(marks.first.at, greaterThanOrEqualTo(from - 366 * minutesPerDay));
    expect(marks.last.at, lessThanOrEqualTo(to + 366 * minutesPerDay));
  });
}
