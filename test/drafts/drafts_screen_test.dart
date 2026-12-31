import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/autosave/autosave.dart';
import 'package:ghostkey/offline/mirror.dart';
import 'package:ghostkey/screens/apparition/apparition_screen.dart';
import 'package:ghostkey/screens/apparition/drafts/drafts_screen.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav_state.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/store/active_project.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Changing draft over a stand-in server that holds two drafts with a chapter
// of the same name in each, which is what makes landing in the wrong one easy.

class _Server {
  String active = 'd1';
  int version = 1;
  final drafts = <String, String>{'d1': 'First draft', 'd2': 'Second draft'};
  final texts = <String, String>{'c-d1': 'old words', 'c-d2': 'other words'};
  final calls = <String>[];
  Object? created;

  /// `METHOD path` answered with this status; 0 is no answer at all.
  final broken = <String, int>{};

  /// The server did as it was asked and the answer was lost.
  bool loseSwitchAnswer = false;
  bool unreadableOnceSwitched = false;

  Map<String, Object> _chapter(String draft) => {
    'id': 'c-$draft',
    'kind': 'chapter',
    'filename': 'Opening.md',
    'version': 1,
    'word_count': 2,
    'updated_at': '',
  };

  bool _has(String draft) => texts.containsKey('c-$draft');

  List<Map<String, Object>> get _list => [
    for (final MapEntry(:key, :value) in drafts.entries)
      {
        'id': key,
        'name': value,
        'is_active': key == active,
        'chapter_count': _has(key) ? 1 : 0,
        'word_count': _has(key) ? 2 : 0,
        'updated_at': '',
      },
  ];

  http.Response answer(http.Request request) {
    final call = '${request.method} ${request.url.path}';
    calls.add(call);
    http.Response json(Object body, [int status = 200]) =>
        http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
    final status = broken[call];
    if (status == 0) throw http.ClientException('no route');
    if (status != null) return json({'error': 'server_error'}, status);

    final body = request.body.isEmpty ? const <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
    final document = RegExp(r'^/api/projects/p/documents/([^/]+)$').firstMatch(request.url.path)?.group(1);
    if (document != null && request.method == 'PUT') {
      texts[document] = body['content'] as String;
      return json({
        'document': {..._chapter(document.substring(2)), 'project_id': 'p', 'content': body['content'], 'created_at': ''},
      });
    }
    switch (call) {
      case 'GET /api/projects/p':
        return json({
          'project': {
            'id': 'p',
            'name': 'Book',
            'title': 'Book',
            'active_draft_id': active,
            'metadata_version': version,
            'saved_prompts': <Object>[],
          },
          'draft': {'id': active, 'name': drafts[active]!, 'version': 1},
          'chapters': [if (_has(active)) _chapter(active)],
          'notes': <Object>[],
          'assets': <Object>[],
        });
      case 'GET /api/projects/p/drafts':
        return json({'drafts': _list});
      case 'PUT /api/projects/p/active-draft':
        active = body['draft_id'] as String;
        version++;
        if (unreadableOnceSwitched) broken['GET /api/projects/p'] = 0;
        if (loseSwitchAnswer) throw http.ClientException('lost');
        return json({'drafts': _list});
      case 'POST /api/projects/p/drafts':
        created = body;
        final source = body['source'] as Map<String, dynamic>?;
        drafts['d3'] = body['name'] as String;
        if (source != null) texts['c-d3'] = source['include_prose'] == true ? texts['c-${source['draft_id']}']! : '';
        active = 'd3';
        version++;
        return json({'draft': _list.last, 'drafts': _list}, 201);
      case 'DELETE /api/projects/p/drafts/d2':
        drafts.remove('d2');
        return http.Response('', 204);
      case 'PATCH /api/projects/p/drafts/d2':
        drafts['d2'] = body['name'] as String;
        return json({'draft': {'id': 'd2', 'name': body['name'], 'version': 1, 'chapters': <Object>[]}});
    }
    return json({'error': 'not_found'}, 404);
  }
}

/// A chapter left open under the drafts page, with the editor's own autosave.
class _OpenPage extends StatefulWidget {
  const _OpenPage({required this.document, required this.child});
  final Map<String, Object> document;
  final Widget child;

  @override
  State<_OpenPage> createState() => _OpenPageState();
}

class _OpenPageState extends State<_OpenPage> {
  final text = TextEditingController(text: 'old words');
  late final _autosave = Autosave(
    projectId: 'p',
    documentId: widget.document['id'] as String,
    text: text,
    onSaved: (_) {},
    onRestore: (_) {},
  );

  @override
  void initState() {
    super.initState();
    _autosave.loaded(
      DocumentDto(
        summary: DocumentSummary.fromJson(widget.document),
        projectId: 'p',
        content: text.text,
        createdAt: '',
      ),
    );
  }

  @override
  void dispose() {
    _autosave.dispose();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: widget.child);
}

void main() {
  var server = _Server();

  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => server.answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);
  setUp(() => server = _Server());

  // The home's moon never stops, so nothing here waits for stillness.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  // The open page's last save is let land, or the next test waits for it.
  void draftTest(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
    mirror.debugNewLine();
    // No documents folder, so no journal: the disk only moves in real time.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => null,
    );
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  late ProviderContainer container;
  late TextEditingController page;

  /// The drafts page over the book's home, with `Opening` still open below it.
  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = ChapterNavState(projectId: 'p', refreshProject: () {}, onChaptersNamed: (_, _) {});
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ProjectScope(
            projectId: 'p',
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) {
                  container = ProviderScope.containerOf(context);
                  return _OpenPage(
                    document: server._chapter('d1'),
                    child: TextButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute<void>(builder: (_) => DraftsScreen(state: state))),
                      child: const Text('door'),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final active = container.read(activeProjectProvider.notifier)
      ..open(ProjectMeta.fromJson({'id': 'p', 'name': 'Book', 'saved_prompts': <Object>[]}));
    active.setActiveChapter('Opening.md');
    container.listen(projectProvider('p'), (_, _) {});

    page = tester.state<_OpenPageState>(find.byType(_OpenPage)).text;
    await settle(tester);
    await tester.tap(find.text('door'));
    await settle(tester);
    expect(find.text('First draft'), findsOneWidget);
  }

  Future<void> pick(WidgetTester tester, String draft, String entry) async {
    await tester.tap(find.text(draft));
    await settle(tester);
    await tester.tap(find.text(entry));
    await settle(tester);
  }

  void expectNoSwitch() {
    expect(server.active, 'd1');
    expect(server.calls, isNot(contains('PUT /api/projects/p/active-draft')));
    expect(find.byType(ApparitionScreen), findsNothing);
    expect(find.text('Still in the same draft'), findsOneWidget);
    expect(container.read(activeProjectProvider).activeChapter, 'Opening.md');
  }

  draftTest('switching saves the words just typed in the old draft, then opens the other', (tester) async {
    await pump(tester);
    page.text = 'old words and more';
    await pick(tester, 'Second draft', 'Write in this draft');

    expect(server.texts, {'c-d1': 'old words and more', 'c-d2': 'other words'});
    expect(
      server.calls.indexOf('PUT /api/projects/p/documents/c-d1'),
      lessThan(server.calls.indexOf('PUT /api/projects/p/active-draft')),
    );
    expect(container.read(activeProjectProvider).activeChapter, isNull);
    final book = container.read(projectProvider('p')).requireValue;
    expect(chaptersInTree(book.chapters).single.id, 'c-d2');
    expect(find.byType(ApparitionScreen), findsOneWidget);
    expect(find.byType(DraftsScreen), findsNothing);
    expect(find.text('Opening'), findsWidgets);

    // Nothing goes to the old draft once the book has left it.
    final switched = server.calls.lastIndexOf('PUT /api/projects/p/active-draft');
    await tester.pump(const Duration(seconds: 11));
    expect(server.calls.skip(switched), isNot(contains('PUT /api/projects/p/documents/c-d1')));
  });

  draftTest('a save that fails stops the switch', (tester) async {
    server.broken['PUT /api/projects/p/documents/c-d1'] = 500;
    await pump(tester);
    page.text = 'old words and more';
    await pick(tester, 'Second draft', 'Write in this draft');
    expectNoSwitch();
  });

  draftTest('no connection stops the switch', (tester) async {
    await pump(tester);
    server.broken['GET /api/projects/p'] = 0;
    await pick(tester, 'Second draft', 'Write in this draft');
    expectNoSwitch();
  });

  draftTest('a switch whose answer was lost still lands in the draft the server is in', (tester) async {
    server.loseSwitchAnswer = true;
    await pump(tester);
    await pick(tester, 'Second draft', 'Write in this draft');
    expect(find.byType(ApparitionScreen), findsOneWidget);
    expect(container.read(projectProvider('p')).requireValue.project.activeDraftId, 'd2');
  });

  draftTest('a switched book that cannot be read shows nothing of the old one until it can', (tester) async {
    server.unreadableOnceSwitched = true;
    await pump(tester);
    await pick(tester, 'Second draft', 'Write in this draft');
    expect(server.active, 'd2');
    expect(find.byType(ApparitionScreen), findsNothing);
    expect(container.read(activeProjectProvider).activeChapter, isNull);

    // There is no way back into the old draft from here.
    await tester.binding.handlePopRoute();
    await settle(tester);
    server.broken.clear();
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.byType(ApparitionScreen), findsOneWidget);
    expect(container.read(projectProvider('p')).requireValue.project.activeDraftId, 'd2');
  });

  draftTest('a new draft copies the words just typed, and opens', (tester) async {
    await pump(tester);
    page.text = 'old words and more';
    await tester.tap(find.bySemanticsLabel('New draft'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Third draft');
    await tester.pump();
    await tester.tap(find.text('CREATE AND OPEN'));
    await settle(tester);

    expect(server.created, {
      'name': 'Third draft',
      'source': {'draft_id': 'd1', 'include_prose': true},
    });
    expect(server.texts['c-d3'], 'old words and more');
    expect(find.byType(ApparitionScreen), findsOneWidget);
    expect(container.read(projectProvider('p')).requireValue.draft.name, 'Third draft');
  });

  draftTest('a new draft can take only the structure of another one, or start blank', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('New draft'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Third draft');
    await tester.tap(find.text('Copy structure only'));
    await tester.pump();
    await tester.tap(find.text('Second draft').last);
    await tester.pump();
    await tester.tap(find.text('CREATE AND OPEN'));
    await settle(tester);
    expect(server.created, {
      'name': 'Third draft',
      'source': {'draft_id': 'd2', 'include_prose': false},
    });
  });

  draftTest('a blank draft opens on no chapters', (tester) async {
    await pump(tester);
    await tester.tap(find.bySemanticsLabel('New draft'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Third draft');
    await tester.tap(find.text('Blank'));
    await tester.pump();
    await tester.tap(find.text('CREATE AND OPEN'));
    await settle(tester);
    expect(server.created, {'name': 'Third draft'});
    expect(container.read(projectProvider('p')).requireValue.chapters, isEmpty);
    expect(find.byType(ApparitionScreen), findsOneWidget);
  });

  draftTest('the draft being written in is only renamed; another can be deleted', (tester) async {
    await pump(tester);
    await tester.tap(find.text('First draft'));
    await settle(tester);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Write in this draft'), findsNothing);
    await tester.tapAt(const Offset(195, 60));
    await settle(tester);

    await pick(tester, 'Second draft', 'Delete');
    expect(find.textContaining('1 chapter will be deleted'), findsOneWidget);
    await tester.tap(find.text('DELETE').last);
    await settle(tester);
    expect(server.drafts.keys, ['d1']);
    expect(find.text('Second draft'), findsNothing);
  });
}
