import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/rewards/ledger.dart';
import 'package:ghostkey/core/text_search.dart';
import 'package:ghostkey/rewards/providers.dart';
import 'package:ghostkey/screens/apparition/home/apparition_home.dart';
import 'package:ghostkey/screens/apparition/home/left_off.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/rewards.dart';
import 'package:ghostkey/server/dto/snippets.dart';
import 'package:ghostkey/server/providers.dart';

// Apparition's home built over fixed reads, with no server behind it: that
// every section the desk's landing has lays out at a phone's width, and the
// doors open what they name. A phone is still the proof.

Map<String, dynamic> docJson(String id, String filename, String updatedAt) => {
  'id': id,
  'kind': 'chapter',
  'filename': filename,
  'version': 1,
  'word_count': 1200,
  'updated_at': updatedAt,
};

final project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [
    docJson('c1', 'One.md', '2026-09-01T10:00:00Z'),
    docJson('c2', 'A rather long chapter title that has to wrap.md', '2026-10-01T10:00:00Z'),
  ],
  'notes': <Object>[],
  'assets': <Object>[],
});

Rewards ledger(int days) {
  final end = DateTime.utc(2026, 10, 2);
  return Rewards(
    target: 500,
    writtenToday: 320,
    days: [
      for (var i = days - 1; i >= 0; i--)
        WordStatsDay(
          day: end.subtract(Duration(days: i)).toIso8601String().substring(0, 10),
          total: 0,
          written: i * 37 % 900,
        ),
    ],
    metDays: const ['2026-09-30'],
    week: const RewardWeek(start: '2026-09-28', ticked: 1, required: 5, catEarned: false),
    catsEarned: 0,
  );
}

void main() {
  testWidgets('the home lays out at a phone width with every section the desk has', (tester) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? opened;
    PassageTarget? landed;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectProvider('p').overrideWith((ref) async => project),
          accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.free, capabilities: [])),
          changeNoteProvider.overrideWith((ref, key) async => 'Changed ${key.documentId} at v${key.version}.'),
          projectPlanProvider('p').overrideWith((ref) async => null),
          projectWordCountProvider('p').overrideWith((ref) async => 2400),
          rewardsProvider(ledgerDays).overrideWith((ref) async => ledger(ledgerDays)),
          rewardsProvider(yearDays).overrideWith((ref) async => ledger(yearDays)),
          snippetsProvider('p').overrideWith(
            (ref) async => const [
              Snippet(id: 's1', documentId: 'c1', quote: 'The fox wore her face.', createdAt: '2026-10-01T10:00:00Z'),
              Snippet(id: 's2', documentId: 'gone', quote: 'Nowhere now.', createdAt: '2026-09-01T10:00:00Z'),
            ],
          ),
          catsProvider.overrideWith((ref) async => const <Cat>[]),
          catCatalogueProvider.overrideWith((ref) async => const <CatSilhouette>[]),
        ],
        child: MaterialApp(
          home: ProjectScope(
            projectId: 'p',
            child: Scaffold(
              body: SingleChildScrollView(
                child: ApparitionHome(
                  onOpen: (filename, {landAt}) {
                    opened = filename;
                    landed = landAt;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Book'), findsOneWidget);
    expect(find.text('2 chapters · 2 400 words'), findsOneWidget);
    expect(find.textContaining('WHERE YOU LEFT OFF'), findsOneWidget);
    expect(find.text('Ch. 2'), findsOneWidget);
    expect(find.text('Changed c2 at v1.'), findsOneWidget);
    expect(find.text('TARGET'), findsOneWidget);
    expect(find.text('1 of 5'), findsOneWidget);
    expect(find.text('days running'), findsOneWidget);
    expect(find.text('MANUSCRIPT'), findsOneWidget);
    expect(find.text('1 line you kept from the page.'), findsOneWidget);

    await tester.tap(find.text('A rather long chapter title that has to wrap'));
    expect(opened, 'A rather long chapter title that has to wrap.md');
    await tester.tap(find.text('“The fox wore her face.”'));
    expect(opened, 'One.md');
    expect(landed?.quote, 'The fox wore her face.');

    for (final range in ['This month', 'This year']) {
      await tester.tap(find.text(range));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }
    // Monthly sums have no daily target to be measured against.
    expect(find.text('TARGET'), findsNothing);
  });

  testWidgets('a chapter saved under an open page asks for one change note, on the way back', (tester) async {
    var version = 1;
    final asked = <int>[];
    final navigator = GlobalKey<NavigatorState>();
    final container = ProviderContainer(
      overrides: [
        accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.free, capabilities: [])),
        projectProvider('p').overrideWith(
          (ref) async => ProjectFull.fromJson({
            'project': {
              'id': 'p',
              'name': 'Book',
              'title': 'Book',
              'active_draft_id': 'd1',
              'saved_prompts': <Object>[],
            },
            'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
            'chapters': [
              {...docJson('c1', 'One.md', '2026-09-01T10:00:00Z'), 'version': version},
            ],
            'notes': <Object>[],
            'assets': <Object>[],
          }),
        ),
        changeNoteProvider.overrideWith((ref, key) async {
          asked.add(key.version);
          return 'Note ${key.version}';
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigator,
          home: ProjectScope(
            projectId: 'p',
            child: Scaffold(body: LeftOff(onOpen: (_, {landAt}) {})),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Note 1'), findsOneWidget);

    navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    for (version = 2; version < 5; version++) {
      container.invalidate(projectProvider('p'));
      await tester.pumpAndSettle();
    }
    version = 5;
    container.invalidate(projectProvider('p'));
    await tester.pumpAndSettle();
    expect(asked, [1]);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(asked, [1, 5]);
    expect(find.text('Note 5'), findsOneWidget);
  });
}
