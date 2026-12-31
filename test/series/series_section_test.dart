import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/mara/series_plot.dart';
import 'package:ghostkey/screens/project/series/series_section.dart';
import 'package:ghostkey/series/series_writes.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:ghostkey/veil/providers.dart';

// The settings' series rows, their sheets and back: each move asked about,
// written, and drawn again. The server lives in the test.

class _Server extends SeriesWrites {
  _Server({required this.at, required this.series});

  /// Book ids by series, first book first.
  final Map<String, List<String>> series;
  String at;
  final writes = <String>[];
  Object? refuseMove;

  bool named(String id) => id != 'own';

  List<Series> list() => [
    for (final e in series.entries)
      Series(id: e.key, name: e.key, implicit: !named(e.key), sortIndex: 0, bookCount: e.value.length),
  ];

  void _place(String to) {
    for (final books in series.values) {
      books.remove('p');
    }
    (series[to] ??= []).add('p');
    at = to;
  }

  @override
  Future<Series> start(String name) async {
    writes.add('start $name');
    series[name] = [];
    return Series(id: name, name: name, implicit: false, sortIndex: 0, bookCount: 0);
  }

  @override
  Future<void> move(String projectId, String seriesId) async {
    writes.add('move $projectId $seriesId');
    if (refuseMove case final e?) throw e;
    _place(seriesId);
  }

  @override
  Future<void> takeOut(String projectId) async {
    writes.add('out $projectId');
    _place('own');
  }

  @override
  Future<void> order(String seriesId, List<String> ids) async {
    writes.add('order $seriesId ${ids.join(',')}');
    series[seriesId] = ids;
  }
}

class _Rows extends ConsumerWidget {
  const _Rows();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider('p')).value?.project;
    final bible = ref.watch(bibleProvider('p')).value;
    return ListView(
      children: [
        Text('bible of ${bible?.seriesId}'),
        if (project != null) SeriesSection(projectId: 'p', seriesId: project.seriesId),
      ],
    );
  }
}

Future<void> _pump(WidgetTester tester, _Server server) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        seriesWritesProvider.overrideWithValue(server),
        projectProvider.overrideWith(
          (ref, id) async => ProjectFull.fromJson({
            'draft': {'id': 'd', 'name': 'Draft 1', 'version': 1, 'is_active': true},
            'project': {
              'id': id,
              'name': 'Moonfall',
              'title': 'Moonfall',
              'series_id': server.at,
              'saved_prompts': <Object>[],
            },
          }),
        ),
        seriesByIdProvider.overrideWith((ref) async => {for (final s in server.list()) s.id: s}),
        seriesBooksProvider.overrideWith(
          (ref, id) async => [
            for (final (i, b) in server.series[id]!.indexed)
              SeriesBook(id: b, title: b == 'p' ? 'Moonfall' : 'Book $b', seriesIndex: i + 1),
          ],
        ),
        bibleProvider.overrideWith(
          (ref, id) async => BibleResponse.fromJson({
            'bible': {'series_id': server.at, 'entities': <Object>[]},
          }),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: _Rows())),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a book joins a series once the author has read what comes along', (tester) async {
    final server = _Server(
      at: 'own',
      series: {
        'own': ['p'],
        'Tides': ['a'],
      },
    );
    await _pump(tester, server);
    expect(find.text('bible of own'), findsOneWidget);

    await _tap(tester, find.text('Not in a series'));
    await _tap(tester, find.text('Tides'));
    expect(find.text('Move Moonfall into Tides?'), findsOneWidget);
    expect(find.textContaining('come along and join'), findsOneWidget);
    expect(server.writes, isEmpty);

    await _tap(tester, _button('Move'));
    expect(server.writes, ['move p Tides']);
    expect(find.text('Tides'), findsOneWidget);
    expect(find.text('Book 2 of 2'), findsOneWidget);
    expect(find.text('bible of Tides'), findsOneWidget);
  });

  testWidgets('cancelling goes back to the list and writes nothing', (tester) async {
    final server = _Server(
      at: 'Tides',
      series: {
        'Tides': ['a', 'p'],
      },
    );
    await _pump(tester, server);
    await _tap(tester, find.text('Tides'));
    await _tap(tester, find.text('Take it out of the series'));
    expect(find.textContaining('keeps a copy of the world bible'), findsOneWidget);
    await _tap(tester, _button('Cancel'));
    expect(find.text('Take it out of the series'), findsOneWidget);
    expect(server.writes, isEmpty);
  });

  testWidgets('a book comes out of its series', (tester) async {
    final server = _Server(
      at: 'Tides',
      series: {
        'Tides': ['a', 'p'],
      },
    );
    await _pump(tester, server);
    await _tap(tester, find.text('Tides'));
    await _tap(tester, find.text('Take it out of the series'));
    await _tap(tester, _button('Take it out'));
    expect(server.writes, ['out p']);
    expect(find.text('Not in a series'), findsOneWidget);
    expect(find.textContaining(' of 2'), findsNothing);
    expect(find.text('bible of own'), findsOneWidget);
  });

  testWidgets('a new series whose move fails is not made twice', (tester) async {
    final server = _Server(
      at: 'own',
      series: {
        'own': ['p'],
      },
    )..refuseMove = ServerError('network_error', 0, 'offline');
    await _pump(tester, server);
    await _tap(tester, find.text('Not in a series'));
    await tester.enterText(find.byType(TextField), 'Embers');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Start Embers'));
    await _tap(tester, _button('Start series'));
    expect(find.text('Could not reach the server. Check your connection.'), findsOneWidget);

    server.refuseMove = null;
    await _tap(tester, _button('Move'));
    expect(server.writes, ['start Embers', 'move p Embers', 'move p Embers']);
    expect(find.text('Embers'), findsOneWidget);
  });

  testWidgets('a place picked renumbers the series around the book', (tester) async {
    final server = _Server(
      at: 'Tides',
      series: {
        'Tides': ['a', 'b', 'p'],
      },
    );
    await _pump(tester, server);
    await _tap(tester, find.text('Book 3 of 3'));
    await _tap(tester, find.text('Book a'));
    expect(server.writes, ['order Tides p,a,b']);
    expect(find.text('Book 1 of 3'), findsOneWidget);
  });
}
