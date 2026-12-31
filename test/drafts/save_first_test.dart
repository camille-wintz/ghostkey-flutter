import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/autosave/autosave.dart';
import 'package:ghostkey/autosave/draft_journal.dart';
import 'package:ghostkey/drafts/save_first.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Words that only the phone has: a page closed before its last save landed,
// or an app killed with some. They go before the draft changes, or it doesn't.

const _summary = DocumentSummary(
  id: 'c1',
  kind: DocumentKind.chapter,
  filename: 'Opening.md',
  version: 4,
  wordCount: 0,
  updatedAt: '',
);

DocumentDto _doc(String content) => DocumentDto(summary: _summary, projectId: 'p', content: content, createdAt: '');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late DraftJournal journal;
  var serverText = '';
  var refuse = '';
  final sent = <Object?>[];

  http.Response answer(http.Request request) {
    http.Response json(Object body, [int status = 200]) =>
        http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
    final document = {..._summary.toJson(), 'project_id': 'p', 'content': serverText, 'created_at': ''};
    return switch ('${request.method} ${request.url.path}') {
      'GET /api/projects/p' => json({
        'project': {'id': 'p', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
        'draft': {'id': 'd1', 'name': 'First', 'version': 1},
        'chapters': [_summary.toJson()],
        'notes': <Object>[],
        'assets': <Object>[],
      }),
      'PUT /api/projects/p/documents/c1' => () {
        sent.add(jsonDecode(request.body));
        return refuse.isEmpty ? json({'document': document}) : json({'error': refuse}, refuse == 'version_conflict' ? 409 : 500);
      }(),
      'GET /api/projects/p/documents/c1' => json({'document': document}),
      _ => json({'error': 'not_found'}, 404),
    };
  }

  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) async => answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);

  setUp(() {
    root = Directory.systemTemp.createTempSync('ghostkey-drafts');
    journal = DraftJournal(root: () async => root);
    sent.clear();
    refuse = '';
    serverText = 'base';
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> leave(String content) =>
      journal.write('p', 'c1', DocumentDraft(content: content, baseVersion: 4, savedAt: 0));

  test('words left on the phone are sent, against the version they were typed on', () async {
    await leave('base and more');
    await saveBeforeSwitch('p', journal: journal);
    expect(sent, [
      {'content': 'base and more', 'base_version': 4},
    ]);
    expect(await journal.read('p', 'c1'), isNull);
  });

  for (final code in ['version_conflict', 'server_error']) {
    test('$code: the switch is stopped, the chapter named and the words kept', () async {
      await leave('base and more');
      refuse = code;
      await expectLater(
        saveBeforeSwitch('p', journal: journal),
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('"Opening"'))),
      );
      expect((await journal.read('p', 'c1'))?.content, 'base and more');
    });
  }

  test('a conflict over the same words is no conflict', () async {
    await leave('base and more');
    refuse = 'version_conflict';
    serverText = 'base and more';
    await saveBeforeSwitch('p', journal: journal);
    expect(await journal.read('p', 'c1'), isNull);
  });

  test('a page closed as its save fails leaves its words to be sent', () async {
    final text = TextEditingController(text: 'base');
    final autosave = Autosave(
      projectId: 'p',
      documentId: 'c1',
      text: text,
      journal: journal,
      onSaved: (_) {},
      onRestore: (_) {},
      save: (_, _, _) async => throw ServerError('network_error', 0),
    )..loaded(_doc('base'));
    text.text = 'base and a last word';
    autosave.dispose();
    text.dispose();
    await saveBeforeSwitch('p', journal: journal);
    expect(sent, [
      {'content': 'base and a last word', 'base_version': 4},
    ]);
  });
}
