import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/revenant/carried_event.dart';
import 'package:ghostkey/screens/revenant/lane_chip.dart';
import 'package:ghostkey/screens/revenant/lane_point_mark.dart';
import 'package:ghostkey/screens/revenant/revenant_screen.dart';
import 'package:ghostkey/screens/revenant/upright_board.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/timelines/find.dart';
import 'package:ghostkey/timelines/point_writes.dart';
import 'package:ghostkey/timelines/providers.dart';

// From the board to the sheet and back: an event tapped, changed, and drawn
// again where the change puts it. The series lives in the test.

int _day(int day) => fromParts(year: 1998, month: 3, day: day);

class _Series extends PointWrites {
  _Series(this._ref) : super(_ref, 's');
  final Ref _ref;
  static Map<String, Map<String, dynamic>> points = {};
  static Object? refuse;

  static List<Timeline> read() => [
    for (final lane in ['a', 'b'])
      Timeline.fromJson({
        'id': lane,
        'name': lane == 'a' ? 'The story' : 'The war',
        'points': [
          for (final p in points.values)
            if (p['timeline_id'] == lane) p,
        ]..sort((x, y) => (x['at'] as int? ?? 0).compareTo(y['at'] as int? ?? 0)),
      }),
  ];

  Future<TimelinePoint> _set(TimelinePoint point, Map<String, dynamic> patch) async {
    if (refuse case final e?) throw e;
    points[point.id] = {...points[point.id]!, ...patch};
    _ref.invalidate(timelinesProvider('s'));
    return TimelinePoint.fromJson(points[point.id]!);
  }

  @override
  Future<TimelinePoint> update(TimelinePoint point, Map<String, dynamic> patch) => _set(point, patch);

  @override
  Future<TimelinePoint> date(TimelinePoint point, String text) => _set(point, {'at': _day(30)});

  @override
  Future<void> remove(TimelinePoint point) async {
    if (refuse case final e?) throw e;
    points.remove(point.id);
    _ref.invalidate(timelinesProvider('s'));
  }
}

Map<String, dynamic> _point(String id, String lane, String title, int day) => {
  'id': id,
  'timeline_id': lane,
  'seq': day,
  'at': _day(day),
  'precision': 'day',
  'title': title,
  'notes': '',
  'weight': 3,
  'also_on': <String>[],
};

Future<void> _open(WidgetTester tester) async {
  _Series.refuse = null;
  _Series.points = {
    'p1': _point('p1', 'a', 'The duel', 1),
    'p2': _point('p2', 'a', 'The wedding', 20),
    'p3': _point('p3', 'b', 'The siege', 5),
  };
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        capabilityProvider.overrideWith((ref, id) => const CapabilityState(granted: true)),
        projectProvider('p').overrideWith(
          (ref) async => ProjectFull.fromJson({
            'project': {
              'id': 'p',
              'name': 'Book',
              'title': 'Book',
              'series_id': 's',
              'active_draft_id': 'd1',
              'saved_prompts': <Object>[],
            },
            'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
            'chapters': <Object>[],
            'notes': <Object>[],
            'assets': <Object>[],
          }),
        ),
        timelinesProvider('s').overrideWith((ref) async => _Series.read()),
        foundTimelinesProvider('p').overrideWith((ref) async => null),
        pointWritesProvider.overrideWith((ref, id) => _Series(ref)),
      ],
      child: const MaterialApp(
        home: ProjectScope(projectId: 'p', child: RevenantScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The room opens on the list; its first card is the story.
  await tester.tap(find.text('The story'));
  await tester.pumpAndSettle();
}

Finder _mark(String title) => find.byWidgetPredicate((w) => w is LanePointMark && w.draw.point.title == title);

/// The When field: the one holding a date, by what it reads.
Finder _field(String text) => find.widgetWithText(TextField, text);

void main() {
  testWidgets('a new date moves the event on the board', (tester) async {
    await _open(tester);
    expect(tester.getTopLeft(_mark('The duel')).dy, lessThan(tester.getTopLeft(_mark('The wedding')).dy));
    await tester.tap(find.text('The duel'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('1 March 1998'), 'ten days after the wedding');
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
    expect(find.text('DONE'), findsNothing);
    expect(_Series.points['p1']!['at'], _day(30));
    expect(tester.getTopLeft(_mark('The duel')).dy, greaterThan(tester.getTopLeft(_mark('The wedding')).dy));
  });

  testWidgets('a save that fails keeps the sheet and what was typed', (tester) async {
    await _open(tester);
    await tester.tap(find.text('The duel'));
    await tester.pumpAndSettle();
    _Series.refuse = ServerError('network_error', 0);
    await tester.enterText(_field('The duel'), 'The ambush');
    // The scrim, the back button and Done are one way out.
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(_field('The ambush'), findsOneWidget);
    expect(find.textContaining("That didn't save."), findsOneWidget);
    _Series.refuse = null;
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
    expect(_Series.points['p1']!['title'], 'The ambush');
    expect(_mark('The ambush'), findsOneWidget);
  });

  testWidgets('what will not save can be left behind', (tester) async {
    await _open(tester);
    await tester.tap(find.text('The duel'));
    await tester.pumpAndSettle();
    _Series.refuse = ServerError('network_error', 0);
    await tester.enterText(_field('The duel'), 'The ambush');
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('CLOSE WITHOUT SAVING'));
    await tester.tap(find.text('CLOSE WITHOUT SAVING'));
    await tester.pumpAndSettle();
    expect(find.text('DONE'), findsNothing);
    expect(_Series.points['p1']!['title'], 'The duel');
  });

  testWidgets('put on another timeline, then deleted from both', (tester) async {
    await _open(tester);
    await tester.tap(find.text('The duel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LaneChip));
    await tester.pumpAndSettle();
    expect(_Series.points['p1']!['also_on'], ['b']);
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.textContaining('comes off every timeline it is on'), findsOneWidget);
    await tester.tap(find.text('TAKE IT OFF'));
    await tester.pumpAndSettle();
    expect(_mark('The duel'), findsNothing);
    expect(_mark('The wedding'), findsOneWidget);
    expect(find.text('DONE'), findsNothing);
  });

  /// Hold `title` and carry it `dy` down the board, in steps as a hand does.
  Future<TestGesture> carry(WidgetTester tester, String title, double dy) async {
    final hand = await tester.startGesture(tester.getCenter(find.text(title)));
    await tester.pump(const Duration(milliseconds: 250));
    for (var i = 0; i < 10; i++) {
      await hand.moveBy(Offset(0, dy / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return hand;
  }

  testWidgets('an event held and dragged says its date, moves there, and can be put back', (tester) async {
    await _open(tester);
    _Series.points['p1']!['end_at'] = _day(2);
    // The board's own zoom: nineteen days between the two events.
    final perDay = (tester.getCenter(_mark('The wedding')).dy - tester.getCenter(_mark('The duel')).dy) / 19;
    final container = ProviderScope.containerOf(tester.element(find.byType(RevenantScreen)));
    container.invalidate(timelinesProvider('s'));
    await tester.pumpAndSettle();
    final hand = await carry(tester, 'The duel', perDay * 5);
    expect(find.text('Was 1 March 1998'), findsOneWidget);
    expect(_Series.points['p1']!['at'], _day(1));
    await hand.up();
    await tester.pumpAndSettle();
    final landed = _Series.points['p1']!['at'] as int;
    expect(toParts(landed).day, 6);
    expect((_Series.points['p1']!['end_at'] as int) - landed, minutesPerDay);
    expect(find.byType(CarriedEvent), findsNothing);
    expect(find.text('DONE'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_Series.points['p1']!['at'], _day(1));
    expect(_Series.points['p1']!['end_at'], _day(2));
  });

  testWidgets('an event brought back to its spot is not moved', (tester) async {
    await _open(tester);
    final hand = await carry(tester, 'The duel', 200);
    await hand.moveBy(const Offset(0, -200));
    await hand.up();
    await tester.pumpAndSettle();
    expect(_Series.points['p1']!['at'], _day(1));
    expect(find.text('Undo'), findsNothing);
    expect(find.text('DONE'), findsNothing);
  });

  testWidgets('a slow tap still opens the event', (tester) async {
    await _open(tester);
    final hand = await tester.startGesture(tester.getCenter(find.text('The duel')));
    await tester.pump(const Duration(milliseconds: 400));
    await hand.up();
    await tester.pumpAndSettle();
    expect(find.text('DONE'), findsOneWidget);
  });

  testWidgets('a move that is refused puts the event back and says so', (tester) async {
    await _open(tester);
    _Series.refuse = ServerError('network_error', 0);
    final hand = await carry(tester, 'The duel', 200);
    await hand.up();
    await tester.pumpAndSettle();
    expect(find.byType(CarriedEvent), findsNothing);
    expect(find.textContaining("wasn't moved"), findsOneWidget);
    expect(_Series.points['p1']!['at'], _day(1));
  });

  testWidgets('held at the edge, the board scrolls on under the event', (tester) async {
    await _open(tester);
    final box = tester.getRect(find.byType(UprightBoard));
    final from = tester.getCenter(find.text('The duel')).dy;
    final hand = await carry(tester, 'The duel', box.bottom - 10 - from);
    final before = tester.widget<CarriedEvent>(find.byType(CarriedEvent)).carry.at;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.widget<CarriedEvent>(find.byType(CarriedEvent)).carry.at, greaterThan(before));
    await hand.cancel();
    await tester.pumpAndSettle();
    expect(find.byType(CarriedEvent), findsNothing);
    expect(_Series.points['p1']!['at'], _day(1));
  });
}
