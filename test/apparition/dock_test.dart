import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/media/library.dart';
import 'package:ghostkey/rewards/ledger.dart';
import 'package:ghostkey/rewards/providers.dart';
import 'package:ghostkey/screens/apparition/apparition_screen.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav_state.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/rewards.dart';
import 'package:ghostkey/server/dto/snippets.dart';
import 'package:ghostkey/server/providers.dart';

// The writing room's dock over fixed reads: the four pages, the plus and its
// menu, and that a list's last row clears it.

Map<String, dynamic> _doc(int i) => {
  'id': 'c$i',
  'kind': 'chapter',
  'filename': 'Title $i.md',
  'version': 1,
  'word_count': 1200,
  'updated_at': '2026-09-01T10:00:00Z',
};

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [for (var i = 1; i <= 30; i++) _doc(i)],
  'notes': <Object>[],
  'assets': <Object>[],
});

const _rewards = Rewards(
  target: 500,
  writtenToday: 0,
  days: [],
  metDays: [],
  week: RewardWeek(start: '2026-09-28', ticked: 0, required: 5, catEarned: false),
  catsEarned: 0,
);

void main() {
  Future<void> settle(WidgetTester tester) async {
    // The home's moon never stops, so nothing here can wait for stillness.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpRoom(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectProvider('p').overrideWith((ref) async => _project),
          accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.free, capabilities: [])),
          changeNoteProvider.overrideWith((ref, key) async => null),
          projectPlanProvider('p').overrideWith((ref) async => null),
          projectWordCountProvider('p').overrideWith((ref) async => 36000),
          rewardsProvider(ledgerDays).overrideWith((ref) async => _rewards),
          snippetsProvider('p').overrideWith((ref) async => const <Snippet>[]),
          catsProvider.overrideWith((ref) async => const <Cat>[]),
          catCatalogueProvider.overrideWith((ref) async => const <CatSilhouette>[]),
          libraryProvider('p').overrideWithValue(const AsyncLoading()),
        ],
        child: const MaterialApp(
          home: ProjectScope(projectId: 'p', child: ApparitionScreen()),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('the plus opens its menu, and off it, back and a page each close it', (tester) async {
    await pumpRoom(tester);
    for (final close in [
      () => tester.tapAt(const Offset(40, 300)),
      () => tester.binding.handlePopRoute(),
      () => tester.tap(find.text('Chapters')),
    ]) {
      await tester.tap(find.bySemanticsLabel('Add to the book'));
      await settle(tester);
      for (final label in ['New chapter', 'New folder', 'New note']) {
        expect(find.text(label), findsOneWidget);
      }
      await close();
      await settle(tester);
      expect(find.text('New note'), findsNothing);
      expect(find.byType(ApparitionScreen), findsOneWidget);
    }
    expect(find.text('Title 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New folder asks for its name before anything moves', (tester) async {
    await pumpRoom(tester);
    await tester.tap(find.bySemanticsLabel('Add to the book'));
    await settle(tester);
    await tester.tap(find.text('New folder'));
    await settle(tester);
    expect(find.text('Folder name'), findsOneWidget);
    expect(find.text('New note'), findsNothing);
  });

  testWidgets('the last chapter scrolls clear of the dock', (tester) async {
    await pumpRoom(tester);
    await tester.tap(find.text('Chapters'));
    await settle(tester);
    await tester.drag(find.text('Title 5'), const Offset(0, -3000));
    await settle(tester);
    expect(
      tester.getBottomLeft(find.text('Title 30')).dy,
      lessThan(tester.getTopLeft(find.bySemanticsLabel('Add to the book')).dy),
    );
  });

  test('a new folder is handed to the list once', () {
    final state = ChapterNavState(projectId: 'p', refreshProject: () {}, onChaptersNamed: (_, _) {});
    addTearDown(state.dispose);
    String? shown;
    state.addListener(() => shown ??= state.takeNewFolder());
    // No server: the write is refused, after the order has been drawn.
    state.createFolder(_project, 'Part one').ignore();
    expect(shown, isNotNull);
    expect((state.chaptersOf(_project).last as ChapterGroup).id, shown);
    expect(state.takeNewFolder(), isNull);
  });
}
