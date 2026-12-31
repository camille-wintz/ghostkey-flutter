import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/mara/plot_writes.dart';
import 'package:ghostkey/mara/plots.dart';
import 'package:ghostkey/mara/providers.dart';
import 'package:ghostkey/screens/mara/mara_room.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/plan.dart';
import 'package:ghostkey/server/dto/plots.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';

// A plot held in Mara's list: renamed, or deleted once confirmed. The book's
// plots live in the test.

class _Plots extends PlotWrites {
  _Plots(this._ref) : super(_ref, 'p');
  final Ref _ref;
  static List<Map<String, dynamic>> rows = [];
  static Object? refuse;

  @override
  Future<void> rename(Plot plot, String name) async {
    if (refuse case final e?) throw e;
    rows.firstWhere((r) => r['id'] == plot.id)['name'] = name;
    _ref.invalidate(plotsProvider('p'));
  }

  @override
  Future<void> delete(Plot plot) async {
    if (refuse case final e?) throw e;
    rows = rows.where((r) => r['id'] != plot.id).toList();
    _ref.invalidate(plotsProvider('p'));
  }
}

Future<void> _open(WidgetTester tester) async {
  _Plots.refuse = null;
  _Plots.rows = [
    {'id': 'a', 'name': 'The heist', 'mode': 'outline'},
    {'id': 'b', 'name': 'The romance', 'mode': 'cards', 'story_map_id': 'm'},
    {'id': 'c', 'name': 'The ghost', 'mode': 'chat', 'session_id': 's'},
  ];
  tester.view.physicalSize = const Size(400, 1400);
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
        plotsProvider('p').overrideWith((ref) async => _Plots.rows.map(Plot.fromJson).toList()),
        foundPlotsProvider('p').overrideWith((ref) async => null),
        storyMapsProvider('p').overrideWith((ref) async => <StoryMap>[]),
        storyTemplatesProvider.overrideWith((ref) async => <StoryTemplate>[]),
        seriesTemplatesProvider.overrideWith((ref) async => <StoryTemplate>[]),
        authoredOutlineProvider('p').overrideWith((ref) async => AuthoredOutline.fromJson(const {})),
        plotWritesProvider.overrideWith((ref, id) => _Plots(ref)),
      ],
      child: const MaterialApp(
        home: ProjectScope(projectId: 'p', child: MaraRoom()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _hold(WidgetTester tester, String plot, String action) async {
  await tester.longPress(find.text(plot));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a held plot is renamed', (tester) async {
    await _open(tester);
    await _hold(tester, 'The heist', 'Rename');
    await tester.enterText(find.byType(TextField), 'The long con');
    await tester.tap(find.widgetWithText(GkButton, 'RENAME'));
    await tester.pumpAndSettle();
    expect(find.text('The long con'), findsOneWidget);
    expect(find.text('The heist'), findsNothing);
  });

  testWidgets('a held plot is deleted only once confirmed', (tester) async {
    await _open(tester);
    await _hold(tester, 'The romance', 'Delete');
    expect(find.textContaining('The board and its cards go for good'), findsOneWidget);
    await tester.tap(find.text('KEEP'));
    await tester.pumpAndSettle();
    expect(find.text('The romance'), findsOneWidget);

    await _hold(tester, 'The romance', 'Delete');
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.text('The romance'), findsNothing);
    expect(find.text('The heist'), findsOneWidget);
  });

  testWidgets('a new plot is worked one of three ways, or is the series', (tester) async {
    await _open(tester);
    await tester.tap(find.widgetWithText(GkButton, 'NEW PLOT'));
    await tester.pumpAndSettle();
    expect(find.text('Talk it through'), findsOneWidget);
    expect(find.text('Plot your series'), findsOneWidget);
  });

  testWidgets('a conversation says it can come back, and a refused delete says so', (tester) async {
    await _open(tester);
    _Plots.refuse = ServerError('network_error', 0);
    await _hold(tester, 'The ghost', 'Delete');
    expect(find.textContaining('moves to the Archive'), findsOneWidget);
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.textContaining("The plot wasn't deleted."), findsOneWidget);
    expect(find.text('The ghost'), findsOneWidget);
  });
}
