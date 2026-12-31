import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/capability.dart';
import 'package:ghostkey/corkboard/board_editor.dart';
import 'package:ghostkey/screens/corkboard/board_hero.dart';
import 'package:ghostkey/screens/corkboard/board_preview.dart';
import 'package:ghostkey/screens/corkboard/board_screen.dart';
import 'package:ghostkey/screens/corkboard/board_viewer.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/veil/entity_mind_map.dart';
import 'package:ghostkey/screens/veil/entity_screen.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/corkboard/api.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/surface.dart';
import 'package:ghostkey/veil/card_map.dart';
import 'package:ghostkey/veil/entity_interview.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// A magic system's mind map on its card, over a server held in memory: shown,
// opened, edited and come back from, waited for, and absent.

Map<String, Object?> _board(String id, String? entity) => {
  'id': id,
  'series_id': 's',
  'name': 'Board $id',
  'sort_index': 0,
  'version': 1,
  'entity_id': entity,
  'updated_at': '2026-12-31T10:00:00Z',
};

Map<String, Object?> _note(String id, String words, double y) => {
  'id': id,
  'x': 0,
  'y': y,
  'width': 240,
  'z': 1,
  'note': words,
};

class _Server {
  final boards = <Map<String, Object?>>[];
  final blocks = <String, List<Object?>>{};
  final interviews = <Map<String, dynamic>>[];
  String type = 'magic';

  /// The `card_map` job's status, when there is one.
  String? job;

  static http.Response _json(Object body, [int status = 200]) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  Map<String, Object?> get _job => {
    'id': 'j1',
    'kind': 'card_map',
    'project_id': 'p',
    'label': 'Draw the board',
    'status': job,
    'subject': 'e1',
  };

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path;
    if (path.endsWith('/interview')) {
      interviews.add(jsonDecode(request.body) as Map<String, dynamic>);
      return _json({
        'question': {'label': 'Cost', 'heading': 'Rules', 'question': 'What does it cost?', 'target': ''},
      });
    }
    if (path.endsWith('/bible')) {
      return _json({
        'bible': {
          'series_id': 's',
          'entities': [
            {'id': 'e1', 'key': 'tide', 'type': type, 'name': 'tide', 'notes': 'The sea takes what it lends.'},
          ],
        },
      });
    }
    if (path.endsWith('/seance/boards')) return _json({'boards': boards});
    if (path.contains('/seance/boards/')) {
      final id = path.split('/').last;
      if (request.method == 'PATCH') {
        blocks[id] = (jsonDecode(request.body) as Map)['blocks'] as List<Object?>;
      }
      return _json({
        'board': {..._board(id, 'e1'), 'blocks': blocks[id]},
      });
    }
    if (path.endsWith('/research')) return _json({'runs': <Object>[]});
    if (path.endsWith('/media')) return _json({'items': <Object>[], 'folders': <Object>[]});
    if (path.endsWith('/dossiers')) return _json({'dossiers': <String, Object>{}});
    if (path.endsWith('/jobs')) {
      return _json({
        'jobs': [if (job != null) _job],
      });
    }
    if (path.contains('/jobs/')) return _json({'job': _job});
    return _json({'error': 'not_found'}, 404);
  }
}

late _Server _server;

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': <Object>[],
  'notes': <Object>[],
  'assets': <Object>[],
});

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        projectProvider('p').overrideWith((ref) async => _project),
        capabilityProvider.overrideWith((ref, id) => const CapabilityState(granted: true)),
      ],
      child: const MaterialApp(
        home: ProjectScope(
          projectId: 'p',
          child: Scaffold(body: Navigator(onGenerateRoute: _card)),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Route<void> _card(RouteSettings _) => MaterialPageRoute(builder: (_) => const EntityScreen(entityKey: 'tide'));

Finder get _door =>
    find.byWidgetPredicate((w) => w is LitSurface && w.semanticLabel == 'Open this board in Ouija Board');

void _test(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
  _server = _Server();
  await body(tester);
  await tester.pumpWidget(const SizedBox());
  // The poll in flight ends on its next look.
  await tester.pump(const Duration(seconds: 3));
});

void main() {
  setUpAll(() async {
    debugServerBaseUrl = 'http://ghostkey.test';
    _server = _Server();
    // The app keeps the first client it makes, so this one answers every test.
    await http.runWithClient(() => listBoards('p'), () => MockClient((request) => _server.answer(request)));
  });

  _test('a magic system shows its own map, which opens and comes back', (tester) async {
    _server.boards.addAll([_board('other', null), _board('b1', 'e1')]);
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    await _open(tester);
    expect(find.text('BOARD'), findsOneWidget);
    expect(find.textContaining('The sea lends', findRichText: true), findsOneWidget);
    expect(tester.widget<BoardPreview>(find.byType(BoardPreview)).boardId, 'b1');

    await tester.tap(_door);
    await _settle(tester);
    expect(tester.widget<BoardScreen>(find.byType(BoardScreen)).boardId, 'b1');

    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await _settle(tester);
    expect(find.byType(BoardScreen), findsNothing);
    expect(find.byType(EntityScreen), findsOneWidget);
    expect(_door, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  _test('a board changed in Ouija Board is read again on the card, and opened as saved', (tester) async {
    _server.boards.add(_board('b1', 'e1'));
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    await _open(tester);
    await tester.tap(_door);
    await _settle(tester);
    BoardEditor editor() => tester.widget<BoardViewer>(find.byType(BoardViewer)).editor;
    editor().write('n1', 'The moon takes');
    // Left before the autosave's debounce has passed.
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await _settle(tester);
    expect(find.textContaining('The moon takes', findRichText: true), findsOneWidget);

    await tester.tap(_door);
    await _settle(tester);
    expect(editor().blocks.single.note, 'The moon takes');
  });

  _test('a magic system with no map has no band', (tester) async {
    _server.boards.add(_board('other', null));
    await _open(tester);
    expect(find.byType(EntityScreen), findsOneWidget);
    expect(find.text('The sea takes what it lends.', findRichText: true), findsOneWidget);
    expect(find.byType(EntityMindMap), findsNothing);
    expect(find.text('BOARD'), findsNothing);
  });

  _test('another kind of card never shows one', (tester) async {
    _server.type = 'term';
    _server.boards.add(_board('b1', 'e1'));
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    await _open(tester);
    expect(find.byType(EntityScreen), findsOneWidget);
    expect(find.byType(EntityMindMap), findsNothing);
  });

  _test('a map being drawn as the card opens lands on it', (tester) async {
    _server.job = 'running';
    await _open(tester);
    expect(find.byType(EntityMindMap), findsNothing);
    _server.boards.add(_board('b1', 'e1'));
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    _server.job = 'done';
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);
    expect(find.byType(EntityMindMap), findsOneWidget);
  });

  _test('a map started by the interview is found once it closes', (tester) async {
    await _open(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(EntityScreen)));
    final looking = container.read(cardMapRunProvider((projectId: 'p', entityId: 'e1')).notifier).lookAgain();
    _server.job = 'running';
    await tester.pump(const Duration(seconds: 2));
    await looking;
    await _settle(tester);
    expect(find.byType(EntityMindMap), findsNothing);
    _server.boards.add(_board('b1', 'e1'));
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    _server.job = 'done';
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester);
    expect(find.byType(EntityMindMap), findsOneWidget);
  });

  _test('an interview that filed something tells the server it is over', (tester) async {
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (_, r, _) {
            ref = r;
            return const SizedBox();
          },
        ),
      ),
    );
    final card = BibleEntity.fromJson({'id': 'e1', 'key': 'tide', 'type': 'magic', 'name': 'tide', 'notes': 'Words.'});

    final skipped = EntityInterview(ref, 'p', card);
    await skipped.pick(InterviewCourse.values.first);
    await skipped.next('');
    await skipped.finish('');
    await _settle(tester);
    expect(_server.interviews.any((b) => b['done'] == true), isFalse);

    final answered = EntityInterview(ref, 'p', card);
    await answered.pick(InterviewCourse.values.first);
    await answered.next('A memory, each time.');
    await answered.finish('');
    await _settle(tester);
    expect(_server.interviews.last['done'], true);
    expect(_server.interviews.last['next'], false);

    final typed = EntityInterview(ref, 'p', card);
    await typed.pick(InterviewCourse.values.first);
    await typed.finish('Only at low tide.');
    expect(_server.interviews.last['done'], true);
    expect((_server.interviews.last['answer'] as Map)['text'], 'Only at low tide.');
  });

  _test("Ouija Board's own first page draws the same preview", (tester) async {
    _server.blocks['b1'] = [_note('n1', 'The sea lends', 0)];
    final board = (await tester.runAsync(() async {
      _server.boards.add(_board('b1', null));
      return listBoards('p');
    }))!.single;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [BoardHero(projectId: 'p', board: board, onOpen: () {})],
            ),
          ),
        ),
      ),
    );
    await _settle(tester);
    expect(find.byType(BoardPreview), findsOneWidget);
    expect(find.textContaining('The sea lends', findRichText: true), findsOneWidget);
    expect(find.text('One idea on the board.'), findsOneWidget);
  });
}
