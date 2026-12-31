import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/screens/revenant/board_lane_column.dart';
import 'package:ghostkey/screens/revenant/lane_point_mark.dart';
import 'package:ghostkey/screens/revenant/upright_board.dart';
import 'package:ghostkey/server/dto/timelines.dart';

int _day(int year, int month, int day) => fromParts(year: year, month: month, day: day);

Map<String, Object?> _point(
  String id,
  String lane,
  int seq,
  int? at, {
  String title = '',
  int weight = 1,
  String? doc,
  List<String> also = const [],
}) => {
  'id': id,
  'timeline_id': lane,
  'seq': seq,
  'at': at,
  'precision': 'day',
  'title': title,
  'notes': '',
  'document_id': doc,
  'chapter': doc == null ? null : {'id': doc, 'title': 'Chapter $doc'},
  'weight': weight,
  'also_on': also,
};

List<Timeline> _story() => [
  Timeline.fromJson({
    'id': 'a',
    'name': 'Elena',
    'colour': '',
    'position': 0,
    'points': [
      _point(
        'a1',
        'a',
        1,
        _day(1888, 9, 3),
        title: 'She leaves the convent at night, carrying only the letter',
        weight: 3,
        doc: 'c1',
      ),
      _point('a2', 'a', 2, _day(1888, 9, 4), title: 'The train north'),
      _point('a3', 'a', 3, _day(1888, 9, 4), title: 'Meets the doctor', also: ['b']),
      _point('a4', 'a', 4, null, title: 'Undated: the fever'),
      _point('a5', 'a', 5, _day(1889, 2, 1), title: 'The wedding', weight: 2, doc: 'c2'),
    ],
    'eras': [
      {'id': 'e1', 'name': 'The winter in Prague', 'at': _day(1888, 11, 1), 'end_at': _day(1889, 3, 1)},
    ],
  }),
  for (final lane in ['b', 'c', 'd'])
    Timeline.fromJson({
      'id': lane,
      'name': 'Lane $lane',
      'colour': '',
      'position': 1,
      'points': [
        for (var i = 0; i < 12; i++)
          _point('$lane$i', lane, i, _day(1888, 1 + i, 10), title: 'Event $i on $lane', weight: 1 + i % 3),
      ],
      'eras': const <Object>[],
    }),
];

void main() {
  testWidgets('one timeline lays out, drags and pinches without errors', (tester) async {
    tester.view.physicalSize = const Size(390, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TimelinePoint? opened;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UprightBoard(
            timelines: _story(),
            lane: 0,
            chapterNumber: const {'c1': 1, 'c2': 2},
            onPoint: (p) => opened = p,
            onMove: (_) async {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(UprightBoard), const Offset(-300, -200));
    await tester.pump();
    expect(tester.takeException(), isNull);

    final centre = tester.getCenter(find.byType(UprightBoard));
    final a = await tester.startGesture(centre - const Offset(0, 40));
    final b = await tester.startGesture(centre + const Offset(0, 40));
    await a.moveBy(const Offset(0, -120));
    await b.moveBy(const Offset(0, 120));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(UprightBoard), const Offset(600, 0));
    await tester.pump();
    final wedding = find.text('The wedding');
    if (wedding.evaluate().isNotEmpty) {
      await tester.tap(wedding, warnIfMissed: false);
    }
    expect(opened == null || opened!.id == 'a5', isTrue);
  });

  testWidgets('a drag through time slides the lane without laying it out again', (tester) async {
    tester.view.physicalSize = const Size(390, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UprightBoard(
            timelines: _story(),
            lane: 0,
            chapterNumber: const {'c1': 1, 'c2': 2},
            onPoint: (_) {},
            onMove: (_) async {},
          ),
        ),
      ),
    );
    final column = find.byType(BoardLaneColumn).first;
    final before = tester.widget(column);
    final dot = find.descendant(of: column, matching: find.byType(LanePointMark)).first;
    final at = tester.getTopLeft(dot);

    final gesture = await tester.startGesture(tester.getCenter(find.byType(UprightBoard)));
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(identical(tester.widget(column), before), isTrue);
    expect(tester.getTopLeft(dot).dy, greaterThan(at.dy));
  });
}
