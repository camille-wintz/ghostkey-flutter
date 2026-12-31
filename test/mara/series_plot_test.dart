import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/mara/chapters_ask.dart';
import 'package:ghostkey/mara/plots.dart';
import 'package:ghostkey/mara/providers.dart';
import 'package:ghostkey/mara/series_plot.dart';
import 'package:ghostkey/screens/mara/mara_room.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/jobs.dart';
import 'package:ghostkey/server/dto/plan.dart';
import 'package:ghostkey/server/dto/plots.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/jobs/job_run.dart';
import 'package:ghostkey/server/providers.dart';

// Plot your series, with no server behind it: the questions and their way
// back, the room's door into them, a run found going, and what planning the
// chapters of a series plot asks the chat for.

StoryTemplate _shape(String name, {bool repeat = false}) => StoryTemplate.fromJson({
  'id': name,
  'name': name,
  'description': 'About $name',
  'nodes': [
    {'key': 'b1', 'title': 'Book 1', 'beats': <Object>[], if (repeat) 'repeat': true},
  ],
});

final _book = ProjectFull.fromJson({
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
});

class _Quiet extends FindPlotsRun {
  _Quiet(super.projectId);
  @override
  JobRunState build() => const JobRunState();
}

class _QuietMake extends MakePlotRun {
  _QuietMake(super.projectId);
  @override
  JobRunState build() => const JobRunState();
}

class _Series extends SeriesPlotRun {
  _Series(super.projectId, this.first, this.asked);
  final JobRunState first;
  final List<PlotMode> asked;
  @override
  JobRunState build() => first;
  @override
  Future<void> fromBooks(PlotMode mode) async => asked.add(mode);
}

Future<void> _open(
  WidgetTester tester, {
  required SeriesPlotStart start,
  JobRunState run = const JobRunState(),
  List<PlotMode>? asked,
  List<List<String>>? orders,
  bool granted = true,
}) async {
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The room's picture moves for as long as it is up, and would never settle.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        capabilityProvider.overrideWith(
          (ref, id) => CapabilityState(granted: granted || id != findPlotCapability, label: 'Find plot'),
        ),
        projectProvider('p').overrideWith((ref) async => _book),
        plotsProvider('p').overrideWith((ref) async => const <Plot>[]),
        foundPlotsProvider('p').overrideWith((ref) async => null),
        authoredOutlineProvider('p').overrideWith((ref) async => const AuthoredOutline(text: '')),
        findPlotsRunProvider.overrideWith2(_Quiet.new),
        makePlotRunProvider.overrideWith2(_QuietMake.new),
        seriesPlotRunProvider.overrideWith2((id) => _Series(id, run, asked ?? [])),
        seriesPlotStartProvider('p').overrideWith((ref) async => start),
        seriesTemplatesProvider.overrideWith((ref) async => [_shape('Trilogy'), _shape('Saga', repeat: true)]),
        seriesBooksProvider('s').overrideWith(
          (ref) async => const [
            SeriesBook(id: 'a', title: 'Alder', seriesIndex: 1),
            SeriesBook(id: 'b', title: 'Birch', seriesIndex: 2),
          ],
        ),
        orderSeriesBooksProvider.overrideWithValue((seriesId, ids) async {
          orders?.add(ids);
          return const [];
        }),
      ],
      child: const MaterialApp(
        home: ProjectScope(projectId: 'p', child: MaraRoom()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.tap(what);
  await tester.pumpAndSettle();
}

void main() {
  group('the questions', () {
    test('from the books checks the order, then the way to work it', () {
      final first = SeriesPlotSteps.of(const SeriesPlotStart(books: 3, readable: 2));
      expect((first.step, first.back), (SeriesPlotStep.source, null));
      final order = first.pickSource(books: true);
      expect(order.step, SeriesPlotStep.order);
      final mode = order.confirmOrder();
      expect(mode.step, SeriesPlotStep.mode);
      expect(mode.choose(PlotMode.cards).fromBooks, isTrue);
      expect(mode.back!.step, SeriesPlotStep.order);
      expect(mode.back!.back!.step, SeriesPlotStep.source);
    });

    test('a shape that says how many books it has asks no count', () {
      final mode = SeriesPlotSteps.of(const SeriesPlotStart(books: 2, readable: 1))
          .pickSource(books: false)
          .pickShape(_shape('Trilogy'));
      expect(mode.step, SeriesPlotStep.mode);
      final choice = mode.choose(PlotMode.outline);
      expect((choice.fromBooks, choice.templateId, choice.books), (false, 'Trilogy', null));
      expect(mode.back!.step, SeriesPlotStep.shape);
    });

    test('freeform and a repeating shape ask, never under the books there are', () {
      final shapes = SeriesPlotSteps.of(const SeriesPlotStart(books: 5, readable: 1)).pickSource(books: false);
      expect(shapes.pickShape(_shape('Saga', repeat: true)).step, SeriesPlotStep.count);
      final count = shapes.pickShape(null);
      expect((count.step, count.planned, count.fewest), (SeriesPlotStep.count, 5, 5));
      final mode = count.pickCount(7).confirmCount();
      expect((mode.step, mode.choose(PlotMode.cards).books), (SeriesPlotStep.mode, 7));
      expect(mode.back!.step, SeriesPlotStep.count);
      expect(mode.back!.planned, 7);
      expect(mode.back!.back!.step, SeriesPlotStep.shape);
    });

    test('nothing to read starts at the shapes, with nowhere to go back to', () {
      final first = SeriesPlotSteps.of(const SeriesPlotStart(books: 1, readable: 0));
      expect((first.step, first.back, first.alone), (SeriesPlotStep.shape, null, true));
      expect(first.pickShape(null).planned, 3);
    });

    test('a book on its own has no order to check', () {
      final mode = SeriesPlotSteps.of(const SeriesPlotStart(books: 1, readable: 1)).pickSource(books: true);
      expect(mode.step, SeriesPlotStep.mode);
      expect(mode.back!.step, SeriesPlotStep.source);
    });
  });

  test('a made plot of line series says so', () {
    final plot = Plot.fromJson({'id': 'x', 'about': '', 'line': 'series', 'mode': 'outline', 'words': 0});
    expect(plot.isSeries, isTrue);
  });

  test('a series plot plans every book in a series conversation; a book plot plans the book', () {
    final series = chaptersAsk(board: true, series: true, name: 'The arc');
    expect(series.workMode, 'series');
    expect(series.ask, startsWith('Plan the chapters of every book in my series from my board “The arc”.'));
    final book = chaptersAsk(board: false, series: false);
    expect((book.workMode, book.ask), (null, 'Plan the chapters from my outline.'));
  });

  testWidgets('the order is moved, saved, and the run started in the mode picked', (tester) async {
    final asked = <PlotMode>[];
    final orders = <List<String>>[];
    await _open(tester, start: const SeriesPlotStart(books: 2, readable: 2), asked: asked, orders: orders);
    await _tap(tester, find.text('Plot your series'));
    await _tap(tester, find.text('From the books'));
    expect(find.text('In what order do the books go?'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Move Birch earlier'));
    await _tap(tester, find.text('THIS IS THE ORDER'));
    expect(orders, [
      ['b', 'a'],
    ]);
    await _tap(tester, find.text('Cards'));
    expect(asked, [PlotMode.cards]);
    expect(find.text('How do you want to work it?'), findsNothing);
  });

  testWidgets('a book on its own is told so, and goes to the shapes', (tester) async {
    await _open(tester, start: const SeriesPlotStart(books: 1, readable: 0));
    await _tap(tester, find.text('Plot your series'));
    expect(find.textContaining('stands alone so far'), findsOneWidget);
    expect(find.text('Trilogy'), findsOneWidget);
    expect(find.text('From the books'), findsNothing);
    await _tap(tester, find.text('Freeform'));
    await _tap(tester, find.bySemanticsLabel('One book more'));
    expect(find.text('4'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Back'));
    expect(find.text('Which shape?'), findsOneWidget);
  });

  testWidgets('a run already going holds the door and says what it is doing', (tester) async {
    await _open(
      tester,
      start: const SeriesPlotStart(books: 2, readable: 2),
      run: JobRunState(
        running: true,
        progress: JobProgress.fromJson({
          'label': 'Reading the books',
          'current': 1,
          'total': 2,
          'fraction': 0.2,
          'indeterminate': false,
        }),
      ),
    );
    expect(find.text('Plotting your series'), findsOneWidget);
    expect(find.text('Reading the books… 1/2'), findsOneWidget);
    await tester.tap(find.text('Plotting your series'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Where should it start?'), findsNothing);
  });

  testWidgets('without Find plot, reading the books explains the lock and starts nothing', (tester) async {
    final asked = <PlotMode>[];
    await _open(tester, start: const SeriesPlotStart(books: 1, readable: 1), asked: asked, granted: false);
    await _tap(tester, find.text('Plot your series'));
    await _tap(tester, find.text('From the books'));
    await _tap(tester, find.text('Outline'));
    expect(asked, isEmpty);
    expect(find.textContaining('Find plot is part of'), findsOneWidget);
  });
}
