import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/autosave/draft_journal.dart';
import 'package:ghostkey/offline/mirror.dart';
import 'package:ghostkey/recovery/keep_page.dart';
import 'package:ghostkey/recovery/open_chapter.dart';
import 'package:ghostkey/recovery/providers.dart';
import 'package:ghostkey/screens/apparition/chapter_editor.dart';
import 'package:ghostkey/screens/apparition/document_resolve.dart';
import 'package:ghostkey/screens/apparition/nav/chapter_nav_state.dart';
import 'package:ghostkey/screens/apparition/nav/document_menu.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/apparition/recovery/chapter_versions_screen.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// The phone and another device each hold words the other never saw. Whichever
// is the page, the author is told and can get to the other.

const _phone = 'The train was late, and she wrote.';
const _desk = 'The desk had its own ending.';

/// A journal in memory: a widget test's clock never lets the disk move.
class _Journal extends DraftJournal {
  DocumentDraft? draft;
  final aside = <WordsSetAside>[];

  @override
  Future<void> write(String projectId, String documentId, DocumentDraft draft) async => this.draft = draft;
  @override
  Future<DocumentDraft?> read(String projectId, String documentId) async => draft;
  @override
  Future<void> delete(String projectId, String documentId) async => draft = null;
  @override
  Future<bool> setAside(String projectId, String documentId) async {
    await keepAside(projectId, documentId, draft!);
    draft = null;
    return true;
  }

  @override
  Future<void> keepAside(String projectId, String documentId, DocumentDraft draft) async =>
      aside.insert(0, WordsSetAside(id: '${aside.length}', draft: draft));
  @override
  Future<List<WordsSetAside>> listAside(String projectId, String documentId) async => [...aside];
  @override
  Future<void> dropAside(WordsSetAside words) async => aside.removeWhere((w) => w.id == words.id);
}

/// A server that keeps one document and its versions, as the real one does.
class _Server {
  String kind = 'chapter';
  String content = _desk;
  int version = 2;
  bool versionsDown = false;
  final kept = <String>[];
  final writes = <Map<String, dynamic>>[];

  Map<String, dynamic> get doc => {
    'id': 'c1',
    'project_id': 'p',
    'kind': kind,
    'filename': 'One.md',
    'version': version,
    'word_count': 6,
    'content': content,
    'created_at': '2026-12-01T10:00:00Z',
    'updated_at': '2026-12-01T10:00:00Z',
  };

  http.Response answer(http.Request request) {
    http.Response json(Object body, [int status = 200]) =>
        http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
    switch ('${request.method} ${request.url.path}') {
      case 'GET /api/projects/p/documents/c1':
        return json({'document': doc});
      case 'PUT /api/projects/p/documents/c1':
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        writes.add(body);
        final base = body['base_version'];
        if (base != null && base != version) return json({'error': 'version_conflict', 'current': doc}, 409);
        content = body['content'] as String;
        version++;
        return json({'document': doc});
      case 'POST /api/projects/p/documents/c1/versions' when kind == 'chapter':
        kept.add(content);
        return json({'ok': true});
      case 'GET /api/projects/p/documents/c1/versions' when kind == 'chapter' && !versionsDown:
        return json({
          'versions': [
            for (final (i, text) in kept.indexed)
              {
                'id': 'v$i',
                'document_id': 'c1',
                'content': text,
                'word_count': 6,
                'created_at': '2026-12-02T10:00:00Z',
              },
          ],
        });
      case _:
        return json({'error': 'not_found'}, 404);
    }
  }
}

var _server = _Server();
var _journal = _Journal();

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);
final _restoreButton = _button('Restore');
String _page(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

/// Open the document as [loaded]: the server's copy, or an older one the phone
/// kept for when it is offline.
Future<void> _open(WidgetTester tester, {DocumentDto? loaded}) async {
  mirror.debugNewLine();
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => null,
  );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  final project = ProjectFull.fromJson({
    'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
    'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
    'chapters': [_server.doc],
    'notes': <Object>[],
    'assets': <Object>[],
  });
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        draftJournalProvider.overrideWithValue(_journal),
        projectProvider('p').overrideWith((ref) async => project),
        documentProvider((projectId: 'p', documentId: 'c1'))
            .overrideWith((ref) async => loaded ?? DocumentDto.fromJson(_server.doc)),
      ],
      child: MaterialApp(
        home: ProjectScope(
          projectId: 'p',
          child: Scaffold(
            body: ChapterEditor(
              projectId: 'p',
              documentId: 'c1',
              filename: 'One.md',
              typography: project.project.typography,
              onBack: () {},
              onMenu: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

DocumentDto _asOf(int version, String content) =>
    DocumentDto.fromJson({..._server.doc, 'version': version, 'content': content});

class _Open implements OpenChapter {
  _Open(this.text);
  @override
  String text;
  @override
  bool get capturing => false;
  @override
  Future<void> settle() async {}
  @override
  Future<void> restore(String content) async => text = content;
}

void main() {
  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => _server.answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);
  setUp(() {
    _server = _Server();
    _journal = _Journal();
  });

  // First: the app's one session goes with the first widget tree.
  test('with nobody to tell, nothing is written over', () async {
    final root = Directory.systemTemp.createTempSync('ghostkey-two');
    addTearDown(() => root.deleteSync(recursive: true));
    await expectLater(
      sendRestored(
        'p',
        'c1',
        _phone,
        baseVersion: 1,
        canTell: () => false,
        onKept: () => fail('told'),
        journal: DraftJournal(root: () async => root),
      ),
      throwsA(isA<ServerError>().having((e) => e.code, 'code', 'version_conflict')),
    );
    expect(_server.content, _desk);
  });

  for (final kind in ['chapter', 'note']) {
    testWidgets('$kind changed elsewhere: told on opening, and both texts can be the page', (tester) async {
      _server.kind = kind;
      _journal.draft = const DocumentDraft(content: _phone, baseVersion: 1, savedAt: 1764670000000);
      await _open(tester);
      expect(_page(tester), _desk);
      expect(find.text('Words from this phone were waiting'), findsOneWidget);
      expect(_server.writes, isEmpty);

      await tester.tap(find.text('See Earlier versions'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Only on this phone'), findsOneWidget);
      await tester.tap(find.text(_phone));
      await tester.pumpAndSettle();
      await tester.tap(_restoreButton);
      await tester.pumpAndSettle();

      expect(_page(tester), _phone);
      expect(_server.content, _phone);
      final other = kind == 'chapter' ? _server.kept : [for (final w in _journal.aside) w.draft.content];
      expect(other, [_desk]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("a note's menu leads to its words only when some were set aside", (tester) async {
    _server.kind = 'note';
    final note = DocumentSummary.fromJson(_server.doc);
    final book = ProjectFull.fromJson({
      'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
      'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
      'chapters': <Object>[],
      'notes': [_server.doc],
      'assets': <Object>[],
    });
    final state = ChapterNavState(projectId: 'p', refreshProject: () {}, onChaptersNamed: (_, _) {});
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [draftJournalProvider.overrideWithValue(_journal)],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showDocumentMenu(
                  context,
                  ref,
                  state: state,
                  recent: RecentRename(),
                  data: book,
                  doc: note,
                  open: _Open(_desk),
                ),
                child: const Text('door'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('door'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Earlier versions'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    _journal.aside.add(
      const WordsSetAside(id: 'a', draft: DocumentDraft(content: _phone, baseVersion: 1, savedAt: 0)),
    );
    await tester.tap(find.text('door'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Earlier versions'));
    await tester.pumpAndSettle();
    expect(find.text(_phone), findsOneWidget);
  });

  testWidgets('"Keep writing" leaves the words where they were put', (tester) async {
    _journal.draft = const DocumentDraft(content: _phone, baseVersion: 1, savedAt: 0);
    await _open(tester);
    await tester.tap(_button('Keep writing'));
    await tester.pumpAndSettle();
    expect(_page(tester), _desk);
    expect(_journal.aside.single.draft.content, _phone);
  });

  testWidgets('reopened offline, then sent: what the other device wrote is kept first', (tester) async {
    _journal.draft = const DocumentDraft(content: _phone, baseVersion: 1, savedAt: 0);
    await _open(tester, loaded: _asOf(1, 'The train'));
    expect(_page(tester), _phone);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('This chapter was also changed on another device'), findsOneWidget);
    expect((_page(tester), _server.content), (_phone, _phone));
    expect(_server.kept, [_desk]);
  });

  testWidgets('a draft nobody else wrote over comes back without a word', (tester) async {
    _server
      ..content = 'The train'
      ..version = 1;
    _journal.draft = const DocumentDraft(content: _phone, baseVersion: 1, savedAt: 0);
    await _open(tester);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect((_page(tester), _server.content), (_phone, _phone));
    expect(_server.kept, isEmpty);
    expect(_button('Keep writing'), findsNothing);
  });

  testWidgets('what is on the phone is listed when the server will not answer', (tester) async {
    _server.versionsDown = true;
    _journal.aside.add(
      const WordsSetAside(
        id: 'a',
        draft: DocumentDraft(content: _phone, baseVersion: 1, savedAt: 0),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [draftJournalProvider.overrideWithValue(_journal)],
        child: MaterialApp(
          home: ChapterVersionsScreen(projectId: 'p', documentId: 'c1', title: 'One', open: _Open(_desk)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_phone), findsOneWidget);
    expect(find.textContaining('Only what is on this phone'), findsOneWidget);
  });
}
