import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/media/library.dart';
import 'package:ghostkey/screens/apparition/document_resolve.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav_state.dart';
import 'package:ghostkey/screens/apparition/nav/hold_list.dart';
import 'package:ghostkey/screens/apparition/nav/notes_nav.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';

// The chapter and note lists over fixed reads: folders open in place, every row
// starts on one edge, the plan's dots filter, and a hold is a menu when still
// and a drag when it moves.

Map<String, dynamic> _doc(String id, String filename) => {
  'id': id,
  'kind': 'chapter',
  'filename': filename,
  'version': 1,
  'word_count': 1200,
  'updated_at': '2026-09-01T10:00:00Z',
};

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [
    _doc('c1', 'Alpha.md'),
    _doc('c2', 'Beta.md'),
    {
      'id': 'g1',
      'name': 'Part Two',
      'chapters': [_doc('c3', 'Gamma.md'), _doc('c4', 'Delta.md')],
    },
    _doc('c5', 'Epsilon.md'),
  ],
  'notes': <Object>[],
  'assets': <Object>[],
});

void main() {
  late List<String> opened;

  Future<void> pumpNav(WidgetTester tester, {ProjectFull? project, ProjectPlan? plan, bool notes = false}) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    opened = [];
    final state = ChapterNavState(projectId: 'p', refreshProject: () {}, onChaptersNamed: (_, _) {});
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectProvider('p').overrideWith((ref) async => project ?? _project),
          projectPlanProvider('p').overrideWith((ref) async => plan),
          projectWordCountProvider('p').overrideWith((ref) async => 6000),
          libraryProvider('p').overrideWithValue(const AsyncLoading()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: notes
                ? NotesNav(
                    state: state,
                    rename: RecentRename(),
                    shown: true,
                    onBack: () {},
                    onOpen: opened.add,
                    onOpenSeriesNote: (_) {},
                  )
                : ChapterNav(state: state, rename: RecentRename(), shown: true, onBack: () {}, onOpen: opened.add),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a folder holds its chapters in place, and folds', (tester) async {
    await pumpNav(tester);
    expect(find.text('2 chapters · 2 400 words'), findsOneWidget);
    expect(find.text('Gamma'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'numbered from the whole book');
    expect(find.text('New chapter in Part Two'), findsOneWidget);
    final edge = tester.getTopLeft(find.text('Alpha')).dx;
    expect(tester.getTopLeft(find.text('Part Two')).dx, edge);
    expect(tester.getTopLeft(find.text('Gamma')).dx, edge);

    await tester.tap(find.text('Gamma'));
    expect(opened, ['Gamma.md']);
    await tester.tap(find.text('Part Two'));
    await tester.pumpAndSettle();
    expect(find.text('Gamma'), findsNothing);
    expect(find.text('New chapter in Part Two'), findsNothing);
  });

  testWidgets('a chapter with no number starts on the left edge, no gap before it', (tester) async {
    final titled = _project.copyWith(
      chapters: [
        for (final d in [_doc('c1', 'Prologue.md'), _doc('c2', '1. Landfall.md')]) DocumentSummary.fromJson(d),
      ],
    );
    await pumpNav(tester, project: titled);
    expect(tester.getTopLeft(find.text('Prologue')).dx, tester.getTopLeft(find.text('1')).dx);
  });

  testWidgets('a search by title keeps the folder a match is in, and back closes it', (tester) async {
    await pumpNav(tester);
    await tester.tap(find.bySemanticsLabel('Find a chapter by its title'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'delt');
    await tester.pumpAndSettle();
    expect(find.text('Delta'), findsOneWidget);
    expect(find.text('1 of 2 chapters'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);
    await tester.enterText(find.byType(TextField), 'nothing like it');
    await tester.pumpAndSettle();
    expect(find.text('No chapter by that name.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("the plan's dots are counted, and a press keeps only one kind", (tester) async {
    await pumpNav(
      tester,
      plan: ProjectPlan.fromJson({
        'chapters': [
          {'id': 'r1', 'document_id': 'c4', 'title': 'Delta', 'action': {'kind': 'rewrite'}},
          {'id': 'r2', 'document_id': 'c1', 'title': 'Alpha', 'done': true},
        ],
      }),
    );
    expect(find.text('Rewrite'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Line edit'), findsNothing, reason: 'nothing owes one');
    await tester.tap(find.text('Rewrite'));
    await tester.pumpAndSettle();
    expect(find.text('Delta'), findsOneWidget);
    expect(find.text('Gamma'), findsNothing);
    expect(find.text('Alpha'), findsNothing);
    await tester.tap(find.text('Rewrite'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
  });

  testWidgets('notes have a page of their own', (tester) async {
    await pumpNav(
      tester,
      notes: true,
      project: _project.copyWith(
        notes: [
          DocumentSummary.fromJson({..._doc('n1', 'Loose threads.md'), 'kind': 'note'}),
          DocumentSummary.fromJson({..._doc('n2', 'Lines I cut.md'), 'kind': 'note', 'word_count': 0}),
        ],
      ),
    );
    expect(find.text('2 notes'), findsOneWidget);
    expect(find.text('Empty'), findsOneWidget);
    await tester.tap(find.text('Loose threads'));
    expect(opened, ['Loose threads.md']);
  });

  testWidgets('holding a chapter still opens its menu under the finger, and Move to lists the folders', (tester) async {
    await pumpNav(tester);
    final finger = await tester.startGesture(tester.getCenter(find.text('Alpha')));
    await tester.pump(menuDelay + const Duration(milliseconds: 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget, reason: 'letting go neither closes nor doubles it');
    expect(opened, isEmpty);

    await tester.tap(find.text('Move to'));
    await tester.pumpAndSettle();
    expect(find.text('Part Two'), findsNWidgets(2));
    expect(find.text('Not in a folder'), findsOneWidget);
    expect(find.text('New folder'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('holding then moving is a drag, not a menu', (tester) async {
    await pumpNav(tester);
    final finger = await tester.startGesture(tester.getCenter(find.text('Alpha')));
    await tester.pump(const Duration(milliseconds: 250));
    await finger.moveBy(const Offset(0, 25));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Rename'), findsNothing);
    await finger.moveBy(const Offset(0, -25));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsNothing);
  });

  testWidgets('holding a folder offers rename and delete, not a move', (tester) async {
    await pumpNav(tester);
    await tester.longPress(find.text('Part Two'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Move to'), findsNothing);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Part Two"?'), findsOneWidget);
  });
}
