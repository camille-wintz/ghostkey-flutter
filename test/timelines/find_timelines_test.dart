import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/revenant/revenant_screen.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/timelines.dart';
import 'package:ghostkey/server/jobs/job_run.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/timelines/find.dart';
import 'package:ghostkey/timelines/providers.dart';
import 'package:ghostkey/ui/button.dart';

// Find timelines in Revenant, with no server behind it: the list read off a
// run, read against the timelines there are, and the way from the button to
// the lay-out it starts.

Map<String, dynamic> _candidate(String name, String kind, {String? timeline, bool added = false}) => {
  'name': name,
  'kind': kind,
  'about': 'About $name',
  'entity': null,
  'names': ['x'],
  'chapters': [1],
  'timeline_id': timeline,
  'added': added,
};

Timeline _timeline(String id, String name, {int? at}) => Timeline.fromJson({
  'id': id,
  'name': name,
  'points': [
    {'id': '$id-1', 'timeline_id': id, 'seq': 1, 'at': at, 'precision': 'day', 'title': 'An event', 'weight': 1},
  ],
});

ProjectFull _book({required int words}) => ProjectFull.fromJson({
  'project': {
    'id': 'p',
    'name': 'Book',
    'title': 'Book',
    'series_id': 's',
    'active_draft_id': 'd1',
    'saved_prompts': <Object>[],
  },
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [
    {'id': 'c1', 'kind': 'chapter', 'filename': 'One.md', 'version': 1, 'word_count': words, 'updated_at': ''},
  ],
  'notes': <Object>[],
  'assets': <Object>[],
});

class _Find extends FindTimelinesRun {
  _Find(super.projectId);
  @override
  JobRunState build() => const JobRunState();
}

class _Add extends AddTimelineRun {
  _Add(super.projectId, this.calls);
  final List<(String, String?)> calls;
  @override
  JobRunState build() => const JobRunState();
  @override
  Future<void> add(TimelineCandidate pick, {String? storyStart}) async => calls.add((pick.name, storyStart));
}

Future<void> _open(
  WidgetTester tester, {
  required List<Timeline> timelines,
  List<TimelineCandidate>? found,
  int words = 5000,
  List<(String, String?)>? calls,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The empty room's stars twinkle for as long as it is open.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        capabilityProvider.overrideWith((ref, id) => const CapabilityState(granted: true)),
        projectProvider('p').overrideWith((ref) async => _book(words: words)),
        timelinesProvider('s').overrideWith((ref) async => timelines),
        foundTimelinesProvider('p').overrideWith((ref) async => found),
        findTimelinesRunProvider.overrideWith2(_Find.new),
        addTimelineRunProvider.overrideWith2((id) => _Add(id, calls ?? [])),
      ],
      child: const MaterialApp(
        home: ProjectScope(projectId: 'p', child: RevenantScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('a list reads off a candidates result and keeps each pick whole', () {
    final list = TimelineCandidate.listFrom({
      'candidates': [_candidate('The heist', 'sequence')],
    })!;
    expect(list.single.kind, CandidateKind.sequence);
    expect(list.single.raw['names'], ['x']);
    expect(TimelineCandidate.listFrom(null), isNull);
  });

  test('a tick whose timeline was deleted no longer counts as added', () {
    final c = TimelineCandidate.fromJson(_candidate('Elena', 'character', timeline: 'gone', added: true));
    final alone = c.against(const []);
    expect(alone.added, isFalse);
    expect(alone.timelineId, isNull);
    expect(alone.raw['timeline_id'], isNull);
    final renamed = c.against([_timeline('t', 'elena')]);
    expect(renamed.added, isTrue);
    expect(renamed.madeIn([_timeline('t', 'elena')])!.id, 't');
  });

  testWidgets('a book too short to read says when Find opens', (tester) async {
    await _open(tester, timelines: const [], words: 100);
    expect(find.text('Nothing has happened yet'), findsOneWidget);
    expect(find.textContaining('500 words'), findsOneWidget);
    expect(tester.widget<GkButton>(find.widgetWithText(GkButton, 'FIND THE TIMELINES IN YOUR BOOK')).disabled, isTrue);
    expect(find.text('Start one by hand'), findsOneWidget);
  });

  testWidgets('an undated series asks when the story starts, then lays the pick out', (tester) async {
    final calls = <(String, String?)>[];
    await _open(
      tester,
      timelines: const [],
      found: [TimelineCandidate.fromJson(_candidate('The story', 'story'))],
      calls: calls,
    );
    await tester.tap(find.text('1 FOUND TO ADD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The story'));
    await tester.pumpAndSettle();
    expect(find.text('When does the story start?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '14 March 1998');
    await tester.tap(find.text('ADD THE STORY'));
    await tester.pumpAndSettle();
    expect(calls, [('The story', '14 March 1998')]);
  });

  testWidgets('a dated series adds straight from the foot of the list', (tester) async {
    final calls = <(String, String?)>[];
    await _open(
      tester,
      timelines: [_timeline('t', 'The story', at: 1000000)],
      found: [
        TimelineCandidate.fromJson(_candidate('The story', 'story', timeline: 't', added: true)),
        TimelineCandidate.fromJson(_candidate('The heist', 'sequence')),
      ],
      calls: calls,
    );
    await tester.tap(find.text('1 TO ADD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('The heist'));
    await tester.pumpAndSettle();
    expect(calls, [('The heist', null)]);
  });
}
