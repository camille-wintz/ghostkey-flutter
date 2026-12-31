import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/chat/providers.dart';
import 'package:ghostkey/core/dictation_join.dart';
import 'package:ghostkey/corkboard/providers.dart';
import 'package:ghostkey/screens/corkboard/corkboard_home.dart';
import 'package:ghostkey/screens/corkboard/research_start_screen.dart';
import 'package:ghostkey/server/dto/chat.dart';
import 'package:ghostkey/server/dto/corkboard.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/jobs/job_run.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';

// Ouija Board before its first board: the landing, and where each way in goes.

class _NoRun extends ResearchSourcesRun {
  _NoRun() : super('p');

  @override
  JobRunState build() => const JobRunState();
}

final _waiting = ResearchRun.fromJson({
  'id': 'r',
  'prompt': 'How was a speakeasy run?',
  'sources': [
    {'id': 's', 'url': 'https://a.org', 'title': 'A', 'site': 'A', 'host': 'a.org', 'verdict': 'keep', 'kept': true},
  ],
  'board_id': null,
  'created_at': '2026-12-31T10:00:00Z',
});

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool emptyBook = false,
  List<ResearchRun> runs = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final project = ProjectFull.fromJson({
    'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
    'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
    'chapters': <Object>[],
    'notes': <Object>[],
    'assets': <Object>[],
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        projectProvider('p').overrideWith((ref) async => project),
        boardsProvider('p').overrideWith((ref) async => const []),
        researchRunsProvider('p').overrideWith((ref) async => runs),
        researchSourcesRunProvider('p').overrideWith(_NoRun.new),
        jobEstimateProvider.overrideWith((ref, key) async => 16),
        chatSessionsProvider('p')
            .overrideWith((ref) async => (sessions: const <ChatSessionSummary>[], emptyBook: emptyBook)),
        capabilityProvider.overrideWith((ref, id) => const CapabilityState(granted: true)),
        quotaProvider.overrideWith((ref) async => throw StateError('no server')),
      ],
      child: const MaterialApp(home: CorkboardHome(projectId: 'p')),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final size in const [Size(390, 844), Size(360, 640), Size(800, 1200)]) {
    testWidgets('a room with no boards is listening, at $size', (tester) async {
      await _open(tester, size: size);
      expect(find.text('The board is listening'), findsOneWidget);
      expect(find.text('Ask the board…'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a subject to research opens the research page', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.text('Research a subject'));
    await tester.pump();
    await tester.tap(find.text('Research a subject'));
    await _settle(tester);
    expect(find.byType(ResearchStartScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a board from scratch is named first', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.text('Start a board from scratch'));
    await tester.pump();
    await tester.tap(find.text('Start a board from scratch'));
    await _settle(tester);
    expect(find.text('Name it'), findsOneWidget);
  });

  testWidgets('a question about an empty book is researched, not talked about', (tester) async {
    await _open(tester, emptyBook: true);
    await tester.enterText(find.byType(TextField), 'What did a baker earn in 1890?');
    await tester.tap(find.bySemanticsLabel('Ask'));
    await _settle(tester);
    expect(find.byType(ResearchStartScreen), findsOneWidget);
    expect(find.text('What did a baker earn in 1890?'), findsOneWidget);
  });

  testWidgets('research waiting to be drawn is the list, not the landing', (tester) async {
    await _open(tester, runs: [_waiting]);
    expect(find.text('The board is listening'), findsNothing);
    expect(find.text('How was a speakeasy run?'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GkButton && w.label == 'New board'), findsOneWidget);
  });

  test('spoken words join a question on its one line', () {
    expect(joinSpoken('', 'How far is it'), 'How far is it');
    expect(joinSpoken('How far is it', '? And by\nboat'), 'How far is it? And by boat');
    expect(joinSpoken('How far ', 'is it?'), 'How far is it?');
    expect(joinSpoken('How far is it', '?'), 'How far is it?');
  });
}
