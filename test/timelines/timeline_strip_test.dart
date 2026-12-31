import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/timelines/timeline_strip.dart';

// What a timeline's card says and draws. The same cases hold for the web's
// mirror (ghost-key src/mobile/rooms/revenant/board/timelineStrip.ts).

int _at(int year, [int month = 1]) => fromParts(year: year, month: month);

Timeline _timeline(
  String id,
  List<(int?, int)> points, {
  String precision = 'day',
  List<String> also = const [],
  List<(int, int)> eras = const [],
}) => Timeline.fromJson({
  'id': id,
  'name': id,
  'points': [
    for (final (i, (at, weight)) in points.indexed)
      {
        'id': '$id$i',
        'timeline_id': id,
        'seq': i,
        'at': at,
        'precision': precision,
        'title': 'e',
        'weight': weight,
        'also_on': also,
      },
  ],
  'eras': [
    for (final (from, to) in eras) {'id': '$id$from', 'name': 'era', 'at': from, 'end_at': to},
  ],
});

void main() {
  test('strips share one calendar, and the moon stands behind the turning point', () {
    final strips = timelineStrips([
      _timeline('a', [(_at(1998), 1), (_at(1999), 1), (_at(2000), 3)]),
      _timeline('b', [(_at(1999), 2)]),
    ]);
    expect(strips[0].from, closeTo(0.06, 1e-9));
    expect(strips[0].to, closeTo(0.94, 1e-9));
    expect(strips[0].moon, closeTo(0.94, 1e-9));
    expect(strips[0].points.last.big, isTrue);
    expect(strips[1].points.single.x, strips[0].points[1].x);
  });

  test('a timeline with no dates is spread by order and leaves the calendar alone', () {
    final strips = timelineStrips([
      _timeline('a', [(_at(1998), 1), (_at(1999), 1)]),
      _timeline('new', [(null, 1), (null, 1), (null, 1)]),
      _timeline('empty', []),
    ]);
    expect(strips[0].from, closeTo(0.06, 1e-9));
    expect([for (final p in strips[1].points) p.x], [closeTo(0.06, 1e-9), closeTo(0.5, 1e-9), closeTo(0.94, 1e-9)]);
    expect(strips[1].points.every((p) => p.open), isTrue);
    expect(strips[2].points, isEmpty);
    expect(strips[2].moon, 0.5);
  });

  test('an event shared onto a timeline is drawn there too, and an era alone is a strip', () {
    final strips = timelineStrips([
      _timeline('a', [(_at(1998), 1), (_at(1999), 1)], also: ['b']),
      _timeline('b', []),
      _timeline('c', [], eras: [(_at(1998), _at(1999))]),
    ]);
    expect(strips[1].points, hasLength(2));
    expect(strips[2].eras.single.to, closeTo(0.94, 1e-9));
  });

  test('its span is months within a year, years beyond, and nothing undated', () {
    expect(timelineSpan(_timeline('a', [(_at(1997, 11), 1), (_at(1998, 10), 1)])), 'November to October');
    expect(timelineSpan(_timeline('a', [(_at(1998, 3), 1), (_at(1998, 3), 1)])), 'March');
    expect(timelineSpan(_timeline('a', [(_at(1997, 10) + 20 * minutesPerDay, 1), (_at(1998, 10), 1)])), '1997 to 1998');
    expect(timelineSpan(_timeline('a', [(_at(312), 1), (_at(1998), 1)])), 'year 312 to 1998');
    expect(timelineSpan(_timeline('a', [(_at(1998), 1), (_at(1998), 1)], precision: 'year')), '1998');
    expect(timelineSpan(_timeline('a', [(null, 1)])), isNull);
  });
}
