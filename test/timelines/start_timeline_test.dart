import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/revenant/revenant_screen.dart';
import 'package:ghostkey/screens/revenant/timeline_card.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/timelines/find.dart';
import 'package:ghostkey/timelines/point_writes.dart';
import 'package:ghostkey/timelines/providers.dart';
import 'package:ghostkey/ui/button.dart';

// A timeline started by hand: named, opened, given its first event, and in
// the list on the way back; held there, renamed or deleted. The series lives in the test.

class _Series extends PointWrites {
  _Series(this._ref) : super(_ref, 's');
  final Ref _ref;
  static List<Map<String, dynamic>> timelines = [];
  static Object? refuse;

  static List<Timeline> read() => timelines.map(Timeline.fromJson).toList();

  @override
  Future<Timeline> create(String name) async {
    if (refuse case final e?) throw e;
    timelines = [
      ...timelines,
      {'id': 't${timelines.length}', 'name': name, 'points': <Map<String, dynamic>>[]},
    ];
    _ref.invalidate(timelinesProvider('s'));
    return read().last;
  }

  @override
  Future<Timeline> rename(String timelineId, String name) async {
    if (refuse case final e?) throw e;
    timelines.firstWhere((t) => t['id'] == timelineId)['name'] = name;
    _ref.invalidate(timelinesProvider('s'));
    return read().firstWhere((t) => t.id == timelineId);
  }

  @override
  Future<void> removeTimeline(String timelineId) async {
    if (refuse case final e?) throw e;
    timelines = timelines.where((t) => t['id'] != timelineId).toList();
    _ref.invalidate(timelinesProvider('s'));
  }

  @override
  Future<TimelinePoint> add(String timelineId, String title) async {
    final home = timelines.firstWhere((t) => t['id'] == timelineId);
    final point = {'id': 'p', 'timeline_id': timelineId, 'seq': 1, 'title': title, 'precision': 'day', 'weight': 1};
    home['points'] = [...home['points'] as List<Map<String, dynamic>>, point];
    _ref.invalidate(timelinesProvider('s'));
    return TimelinePoint.fromJson(point);
  }
}

Future<void> _open(WidgetTester tester, {List<String> names = const []}) async {
  _Series.timelines = [
    for (final (i, name) in names.indexed) {'id': 't$i', 'name': name, 'points': <Map<String, dynamic>>[]},
  ];
  _Series.refuse = null;
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The empty room's stars twinkle for as long as it is open.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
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
}

Future<void> _name(WidgetTester tester, String text, String action) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('started by hand, it opens for its first event and stands in the list after', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Start one by hand'));
    await tester.pumpAndSettle();
    await _name(tester, 'The lighthouse', 'MAKE THE TIMELINE');
    expect(find.text('Nothing on this timeline yet.'), findsOneWidget);

    await tester.tap(find.text('Add an event'));
    await tester.pumpAndSettle();
    await _name(tester, 'The lamp goes out', 'ADD THE EVENT');
    // Its sheet, to say when.
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();
    expect(find.text('The lamp goes out'), findsOneWidget);

    // Android's back is the list before it is the book.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TimelineCard), findsOneWidget);
    expect(find.text('One event'), findsOneWidget);
    expect(find.text('1 undated'), findsOneWidget);
  });

  testWidgets('a timeline the server refuses says so and leaves the room as it was', (tester) async {
    await _open(tester);
    _Series.refuse = ServerError('network_error', 0);
    await tester.tap(find.text('Start one by hand'));
    await tester.pumpAndSettle();
    await _name(tester, 'The lighthouse', 'MAKE THE TIMELINE');
    expect(find.textContaining("The timeline wasn't made."), findsOneWidget);
    expect(find.text('Nothing has happened yet'), findsOneWidget);
  });

  testWidgets('a held timeline is renamed', (tester) async {
    await _open(tester, names: ['The lighthouse', 'The court']);
    await tester.longPress(find.text('The court'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'The crown');
    // The sheet's heading says it too.
    await tester.tap(find.widgetWithText(GkButton, 'RENAME'));
    await tester.pumpAndSettle();
    expect(find.text('The crown'), findsOneWidget);
    expect(find.text('The court'), findsNothing);
    expect(find.text('The lighthouse'), findsOneWidget);
  });

  testWidgets('a held timeline is deleted only once confirmed', (tester) async {
    await _open(tester, names: ['The lighthouse', 'The court']);
    Future<void> hold(String answer) async {
      await tester.longPress(find.text('The court'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete “The court”?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    await hold('KEEP');
    expect(find.byType(TimelineCard), findsNWidgets(2));
    _Series.refuse = ServerError('network_error', 0);
    await hold('DELETE');
    expect(find.textContaining("The timeline wasn't deleted."), findsOneWidget);
    expect(find.byType(TimelineCard), findsNWidgets(2));
    _Series.refuse = null;
    await hold('DELETE');
    expect(find.text('The court'), findsNothing);
    expect(find.byType(TimelineCard), findsOneWidget);
  });
}
