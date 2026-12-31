import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/recovery/open_chapter.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav_state.dart';
import 'package:ghostkey/screens/apparition/tabs/history_button.dart';
import 'package:ghostkey/screens/apparition/recovery/chapter_versions_screen.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/store/active_project.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// The three ways back, driven from their doors to the write each one makes,
// over a stand-in server.

final _restore = find.byWidgetPredicate((w) => w is GkButton && w.label == 'Restore');

class _Open implements OpenChapter {
  _Open(this.text, {this.refusal});
  @override
  String text;
  final Object? refusal;
  final restored = <String>[];

  @override
  bool get capturing => false;
  @override
  Future<void> settle() async {}
  @override
  Future<void> restore(String content) async {
    if (refusal case final refusal?) throw refusal;
    restored.add(content);
    text = content;
  }
}

void main() {
  final calls = <String>[];
  var routes = <String, Object>{};

  http.Response answer(http.Request request) {
    final call = '${request.method} ${request.url.path}';
    calls.add(call);
    final body = routes[call];
    return body == null
        ? http.Response('{"error":"not_found"}', 404)
        : http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
  }

  // The app's one client is made on its first call, so it is made here.
  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);

  setUp(() {
    calls.clear();
    routes = {};
  });

  late int treeReads;
  late ProviderContainer container;

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: Builder(builder: (context) {
            container = ProviderScope.containerOf(context);
            return child;
          })),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget doors() {
    treeReads = 0;
    final state = ChapterNavState(projectId: 'p', refreshProject: () => treeReads++, onChaptersNamed: (_, _) {});
    addTearDown(state.dispose);
    return Center(child: HistoryButton(state: state));
  }

  Map<String, Object> version(String id, String content, int words) => {
    'id': id,
    'document_id': 'c',
    'content': content,
    'word_count': words,
    'created_at': '2026-12-01T10:00:00Z',
  };

  Widget door(OpenChapter open) => Builder(
    builder: (context) => TextButton(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChapterVersionsScreen(projectId: 'p', documentId: 'c', title: 'One', open: open),
        ),
      ),
      child: const Text('door'),
    ),
  );

  testWidgets('a chapter version is read, then restored through the open editor', (tester) async {
    routes['GET /api/projects/p/documents/c/versions'] = {
      'versions': [version('v2', 'the page now', 3), version('v1', 'the older page, longer', 4)],
    };
    final open = _Open('the page now');
    await pump(tester, door(open));
    await tester.tap(find.text('door'));
    await tester.pumpAndSettle();
    expect(find.textContaining('the page as it is now'), findsOneWidget);
    expect(find.textContaining('1 more than now'), findsOneWidget);

    // The one the page already is has nothing to restore.
    await tester.tap(find.text('the page now'));
    await tester.pumpAndSettle();
    expect(_restore, findsNothing);
    await tester.goBack();

    await tester.tap(find.text('the older page, longer'));
    await tester.pumpAndSettle();
    await tester.tap(_restore);
    await tester.pumpAndSettle();
    expect(open.restored, ['the older page, longer']);
    expect(find.text('door'), findsOneWidget);
  });

  testWidgets('a refused chapter restore says so and stays', (tester) async {
    routes['GET /api/projects/p/documents/c/versions'] = {
      'versions': [version('v1', 'older', 1)],
    };
    await pump(tester, door(_Open('now', refusal: StateError('No connection just now.'))));
    await tester.tap(find.text('door'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('older'));
    await tester.pumpAndSettle();
    await tester.tap(_restore);
    await tester.pumpAndSettle();
    expect(find.text('Could not restore'), findsOneWidget);
    expect(find.text('No connection just now.'), findsOneWidget);
  });

  testWidgets('a deleted chapter is read, then comes back to the book', (tester) async {
    const chapter = {'id': 'c9', 'kind': 'chapter', 'filename': 'Lost.md', 'version': 3, 'word_count': 2, 'updated_at': ''};
    routes['GET /api/projects/p/deleted-chapters'] = {
      'chapters': [
        {
          'id': 'c9',
          'filename': 'Lost.md',
          'word_count': 2,
          'draft_id': 'd2',
          'draft_name': 'Old draft',
          'draft_is_active': false,
          'deleted_at': '2026-12-01T10:00:00Z',
        },
      ],
    };
    final document = {'document': {...chapter, 'project_id': 'p', 'content': 'lost words', 'created_at': ''}};
    routes['GET /api/projects/p/documents/c9'] = document;
    routes['POST /api/projects/p/documents/c9/restore'] = document;
    await pump(tester, doors());
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deleted chapters'));
    await tester.pumpAndSettle();
    expect(find.textContaining('from Old draft'), findsOneWidget);
    await tester.tap(find.text('Lost'));
    await tester.pumpAndSettle();
    expect(find.text('lost words'), findsOneWidget);
    expect(find.textContaining('a draft you are not writing in now'), findsOneWidget);
    routes['GET /api/projects/p/deleted-chapters'] = {'chapters': <Object>[]};
    await tester.tap(_restore);
    await tester.pumpAndSettle();
    expect(calls, contains('POST /api/projects/p/documents/c9/restore'));
    expect(treeReads, 1);
    expect(find.text('Nothing has been deleted.'), findsOneWidget);
  });

  testWidgets('a book version is read chapter by chapter, then replaces the tree', (tester) async {
    routes['GET /api/projects/p/versions'] = {
      'versions': [
        {
          'id': 'v',
          'name': 'Before the rewrite',
          'source_draft_name': 'First draft',
          'chapter_count': 1,
          'word_count': 2,
          'created_at': '2026-12-01T10:00:00Z',
        },
      ],
    };
    routes['GET /api/projects/p/versions/v'] = {
      'version': <String, Object>{},
      'chapters': [
        {'id': 'x', 'filename': 'One.md', 'folder': 'Part One', 'word_count': 2, 'content': 'kept words'},
      ],
    };
    routes['POST /api/projects/p/versions/v/restore'] = {'draft_id': 'd9'};
    await pump(tester, doors());
    container.read(activeProjectProvider.notifier).setActiveChapter('One.md');
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book versions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Before the rewrite'));
    await tester.pumpAndSettle();
    expect(find.text('Part One · 2 words'), findsOneWidget);
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(_restore, findsNothing);
    expect(find.text('kept words'), findsOneWidget);
    await tester.goBack();
    await tester.tap(_restore);
    await tester.pumpAndSettle();
    expect(calls, contains('POST /api/projects/p/versions/v/restore'));
    expect(container.read(activeProjectProvider).activeChapter, isNull);
    expect(treeReads, 1);
    expect(find.text('History'), findsOneWidget);
  });
}

extension on WidgetTester {
  /// The room bar's back, which is not Material's.
  Future<void> goBack() async {
    state<NavigatorState>(find.byType(Navigator).first).pop();
    await pumpAndSettle();
  }
}
