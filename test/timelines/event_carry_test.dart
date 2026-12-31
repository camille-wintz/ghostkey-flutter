import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/timelines/event_carry.dart';

TimelinePoint _point(int? at) => TimelinePoint.fromJson({'id': 'p', 'at': at, 'precision': 'day', 'title': 'The duel'});

void main() {
  final march = fromParts(year: 1998, month: 3, day: 14);

  test('it lands as finely as the zoom can aim', () {
    expect(snapUnit(1), Precision.hour);
    expect(snapUnit(minutesPerDay / 5), Precision.day);
    expect(snapUnit(minutesPerDay.toDouble()), Precision.month);
    expect(snapUnit(minutesPerDay * 30), Precision.year);
    expect(snapTo(march + 800, Precision.day), march + minutesPerDay);
    expect(snapTo(march + 0.0, Precision.month), fromParts(year: 1998, month: 3));
    expect(snapTo(fromParts(year: -3, month: 11) + 0.0, Precision.year), fromParts(year: -2));
  });

  test('it is held where it was touched, and back on its spot it keeps its date', () {
    const mpp = minutesPerDay / 5;
    final carry = EventCarry(point: _point(march + 90), from: march + 90, finger: march + 500);
    carry.moveTo(march + 500 + 3 * mpp, mpp);
    expect(carry.travelled, isFalse);
    carry.moveTo(march + 500 + 50 * mpp, mpp);
    expect(carry.moved, isTrue);
    expect(carry.date, '24 March 1998');
    carry.moveTo(march + 500, mpp);
    expect(carry.moved, isFalse);
    expect(carry.travelled, isTrue);
    expect(carry.at, march + 90);
  });

  test('an undated event has no date until it is carried to one', () {
    const mpp = minutesPerDay / 5;
    final carry = EventCarry(point: _point(null), from: march, finger: march + 0.0);
    expect(carry.date, isNull);
    carry.moveTo(march + 10 * mpp, mpp);
    expect(carry.moved, isTrue);
    expect(carry.date, '16 March 1998');
  });
}
