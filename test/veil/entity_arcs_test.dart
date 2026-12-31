import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/quota_refusals.dart';
import 'package:ghostkey/purchases/shelf.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/veil/entity_arcs.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/store.dart';
import 'package:ghostkey/server/plots/api.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:ghostkey/veil/arc_run.dart';
import 'package:ghostkey/veil/arcs.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A character's arcs over a server held in memory: reading, asking for one,
// coming back to a run, and what is said when one fails. A phone is still the
// proof.

class _Memory extends ArcMemory {
  final runs = <ArcRunKey, String>{};

  @override
  Future<String?> jobOf(ArcRunKey key) async => runs[key];

  @override
  Future<void> remember(ArcRunKey key, String? jobId) async {
    if (jobId == null) {
      runs.remove(key);
    } else {
      runs[key] = jobId;
    }
  }
}

class _Server {
  final starts = <({String book, Map<String, dynamic> body})>[];
  final plots = <String, List<Map<String, dynamic>>>{'b1': [], 'b2': []};
  final words = <String, int>{'b1': 9000, 'b2': 9000};
  final jobs = <String, Map<String, dynamic>>{};
  http.Response? refusal;

  /// Paths that answer 500.
  final broken = <String>{};

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  void plantJob(String id, String status, {String? detail}) => jobs[id] = {
    'id': id,
    'kind': 'plots_from_book',
    'project_id': 'b1',
    'label': 'Plan a plot line',
    'status': status,
    'progress': status == 'running'
        ? {'label': 'Reading the story outline', 'current': 0, 'total': 1, 'fraction': 0, 'indeterminate': true}
        : null,
    'subject': 'make',
    'error': status == 'error' ? 'failed' : null,
    'error_detail': detail,
  };

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    if (broken.any(path.endsWith)) return _json({'error': 'internal'}, 500);
    final book = RegExp('/projects/([^/]+)/').firstMatch(path)?.group(1);
    if (path == '/api/word-count') {
      return _json({'word_count': words[(jsonDecode(request.body) as Map)['project_id']], 'char_count': 0});
    }
    if (path.endsWith('/plots')) return _json({'plots': plots[book]});
    if (path.endsWith('/paragraphs')) {
      return _json({
        'paragraphs': [
          {'text': '', 'title': 'The closed door', 'heading': true},
          {'text': 'She trusts no one.', 'title': 'Shut in', 'heading': false},
          {'text': 'She lets one letter through.', 'title': 'A crack', 'heading': false},
          {'text': '', 'title': 'The open one', 'heading': true},
          {'text': 'She leaves the key outside.', 'title': 'Unlocked', 'heading': false},
        ],
      });
    }
    if (path.endsWith('/story-maps')) {
      return _json({
        'story_maps': [
          {
            'id': 'm1',
            'template_id': null,
            'name': "Mira's arc",
            'source': 'authored',
            'nodes': [
              {'id': 'c1', 'title': 'First beat', 'description': 'It begins', 'chapters': <Object>[], 'cards': <Object>[]},
            ],
          },
        ],
      });
    }
    if (path.endsWith('/jobs') && request.method == 'POST') {
      if (refusal case final refused?) return refused;
      starts.add((book: book!, body: jsonDecode(request.body) as Map<String, dynamic>));
      plantJob('j1', 'running');
      return _json({'job': jobs['j1']}, 202);
    }
    if (path.contains('/jobs/')) {
      final job = jobs[path.split('/').last];
      return job == null ? _json({'error': 'not_found'}, 404) : _json({'job': job});
    }
    return _json({'error': 'not_found'}, 404);
  }
}

Map<String, dynamic> _plot(String id, {String mode = 'outline', String entity = 'e1', String? map}) => {
  'id': id,
  'name': "Mira's arc",
  'about': '',
  'line': 'character',
  'mode': mode,
  'story_map_id': map,
  'session_id': null,
  'candidate_key': 'k',
  'entity_id': entity,
  'words': 10,
};

BibleEntity _mira({bool series = true, List<String> second = const ['Four.md']}) => BibleEntity.fromJson({
  'id': 'e1',
  'key': 'mira',
  'type': 'character',
  'name': 'mira',
  'chapters': ['One.md'],
  'books': [
    {'project_id': 'b1', 'project_name': 'The Tide Clock', 'mention_count': 1, 'chapters': ['One.md']},
    if (series) {'project_id': 'b2', 'project_name': 'Moonfall', 'mention_count': second.length, 'chapters': second},
  ],
});

late _Server _server;
late _Memory _memory;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _open(WidgetTester tester, BibleEntity entity) async {
  tester.view.physicalSize = const Size(360, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        accessProvider.overrideWith((ref) => throw UnimplementedError()),
        quotaProvider.overrideWith((ref) => throw UnimplementedError()),
        arcMemoryProvider.overrideWithValue(_memory),
        storeShelfProvider.overrideWith((ref) async => StoreShelf.empty),
      ],
      child: MaterialApp(
        home: ProjectScope(
          projectId: 'b1',
          child: Scaffold(
            body: ListView(children: [EntityArcsBand(projectId: 'b1', entity: entity)]),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  // The poll in flight ends on its next look.
  await tester.pump(const Duration(seconds: 2));
}

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

void _test(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
  _server = _Server();
  _memory = _Memory();
  await body(tester);
  await _close(tester);
});

void main() {
  setUpAll(() async {
    debugServerBaseUrl = 'http://ghostkey.test';
    _server = _Server();
    // The app keeps the first client it makes, so this one answers every test.
    await http.runWithClient(() => listPlots('b1'), () => MockClient((request) => _server.answer(request)));
  });

  _test('each book reads its own arc, a beat at a time', (tester) async {
    _server.plots['b1'] = [_plot('p1'), _plot('other', entity: 'e2')];
    _server.plots['b2'] = [_plot('p2', mode: 'cards', map: 'm1')];
    await _open(tester, _mira());

    expect(find.text('THE TIDE CLOCK'), findsOneWidget);
    expect(find.text('Shut in'), findsOneWidget);
    expect(find.text('She trusts no one.'), findsOneWidget);
    expect(find.text('1 OF 3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next beat').first);
    await _settle(tester);
    expect(find.text('A crack'), findsOneWidget);
    // A section's row goes to its first beat.
    await tester.tap(find.text('The open one'));
    await _settle(tester);
    expect(find.text('Unlocked'), findsOneWidget);
    expect(find.text('3 OF 3'), findsOneWidget);

    // The second book's is a board. Mara opens only on the book in hand.
    expect(find.text('First beat'), findsOneWidget);
    expect(_button('Open in Mara'), findsOneWidget);
    expect(find.text('Open Moonfall to change this arc in Mara.'), findsOneWidget);
    expect(_button('As cards'), findsNothing);

    await tester.tap(find.text('THE TIDE CLOCK'));
    await _settle(tester);
    expect(find.text('Unlocked'), findsNothing);
  });

  _test('an arc is asked of the picked book, waited for, and lands', (tester) async {
    _server.plots['b1'] = [_plot('p1')];
    final entity = _mira();
    await _open(tester, entity);
    expect(find.text('Trace another arc'), findsOneWidget);
    await tester.tap(_button('As cards'));
    await _settle(tester);
    expect(_server.starts.single.book, 'b2');
    expect(_server.starts.single.body, containsPair('mode', 'cards'));
    expect(_server.starts.single.body['step'], 'make');
    expect(_server.starts.single.body['plot'], containsPair('entity', 'e1'));
    expect(find.text('Reading the story outline…'), findsOneWidget);
    expect(_button('As cards'), findsNothing);
    expect(_memory.runs.values, ['j1']);

    _server.plots['b2'] = [_plot('p2', mode: 'cards', map: 'm1')];
    _server.plantJob('j1', 'done');
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);
    expect(find.text('First beat'), findsOneWidget);
    expect(_memory.runs, isEmpty);
  });

  _test('with two books to read, the author says which', (tester) async {
    await _open(tester, _mira());
    await tester.tap(find.text('Moonfall'));
    await _settle(tester);
    await tester.tap(_button('As an outline'));
    await _settle(tester);
    expect(_server.starts.single.book, 'b2');
    expect(_server.starts.single.body['mode'], 'outline');
  });

  _test('a run is left and come back to', (tester) async {
    final entity = _mira(series: false);
    await _open(tester, entity);
    await tester.tap(_button('As an outline'));
    await _settle(tester);
    await _close(tester);

    await _open(tester, entity);
    expect(find.text('Reading the story outline…'), findsOneWidget);
    expect(_button('As an outline'), findsNothing);
    expect(_server.starts, hasLength(1));
  });

  _test('a run that failed while away says so, and can be asked again', (tester) async {
    _memory.runs[(projectId: 'b1', entityId: 'e1')] = 'j9';
    _server.plantJob('j9', 'error', detail: 'The server restarted. Run it again.');
    await _open(tester, _mira(series: false));
    expect(find.text('The server restarted. Run it again.'), findsOneWidget);
    expect(_button('As cards'), findsOneWidget);
    expect(_memory.runs, isEmpty);
  });

  _test("another plot's run in the book is not taken for this one", (tester) async {
    _server.refusal = _Server._json({'error': 'job_running'}, 409);
    await _open(tester, _mira(series: false));
    await tester.tap(_button('As cards'));
    await _settle(tester);
    expect(find.textContaining('already running on this book'), findsOneWidget);
    expect(_memory.runs, isEmpty);
  });

  _test('a spent allowance is reported to the wall, not as a failure', (tester) async {
    _server.refusal = _Server._json({'error': 'quota_exceeded', 'feature': 'find_plot'}, 402);
    final walls = <QuotaRefusalReport>[];
    final sub = quotaRefusals.listen(walls.add);
    await _open(tester, _mira(series: false));
    await tester.tap(_button('As cards'));
    await _settle(tester);
    expect(walls, hasLength(1));
    expect(_button('As cards'), findsOneWidget);
    unawaited(sub.cancel());
  });

  _test('a plan refusal opens the padlock notice', (tester) async {
    _server.refusal = _Server._json({
      'error': 'plan_insufficient',
      'label': 'Find plot',
      'required_plan': 'basic',
    }, 403);
    await _open(tester, _mira(series: false));
    await tester.tap(_button('As cards'));
    await _settle(tester);
    expect(find.text('Find plot is part of Basic'), findsOneWidget);
  });

  _test('a short book offers none, and draws nothing', (tester) async {
    _server.words['b1'] = arcMinWords - 1;
    await _open(tester, _mira(series: false));
    expect(find.text('ARC'), findsNothing);
  });

  _test('a list that fails is said, offers no run, and reads again', (tester) async {
    _server.broken.add('/plots');
    await _open(tester, _mira(series: false));
    expect(find.text("The arcs couldn't be read just now."), findsOneWidget);
    expect(_button('As cards'), findsNothing);
    _server.broken.clear();
    _server.plots['b1'] = [_plot('p1')];
    await tester.tap(_button('Try again'));
    await _settle(tester);
    expect(find.text('Shut in'), findsOneWidget);
  });

  _test('an arc that fails to open says so and reads again', (tester) async {
    _server.plots['b1'] = [_plot('p1')];
    _server.broken.add('/paragraphs');
    await _open(tester, _mira(series: false));
    expect(find.text("This arc couldn't be read just now."), findsOneWidget);
    _server.broken.clear();
    await tester.tap(_button('Try again'));
    await _settle(tester);
    expect(find.text('Shut in'), findsOneWidget);
  });
}
