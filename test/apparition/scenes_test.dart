import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/review/providers.dart';
import 'package:ghostkey/dictation/anchor.dart';
import 'package:ghostkey/editor/editor_controller.dart';
import 'package:ghostkey/inline_edit/inline_edit.dart';
import 'package:ghostkey/inline_edit/selected_text.dart';
import 'package:ghostkey/recovery/open_chapter.dart';
import 'package:ghostkey/scenes/providers.dart';
import 'package:ghostkey/screens/apparition/chapter_editor.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/apparition/scene_row.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/client.dart';
import 'package:ghostkey/server/config.dart';
import 'package:ghostkey/offline/mirror.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/inline_edit.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/scenes.dart';
import 'package:ghostkey/server/dto/wisp.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/wisp/providers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// One scene of a chapter open on its own, against a server that keeps the
// chapter and answers its scenes. A phone is still the proof.

const _one = 'The boat came in at dusk. Nobody met it.';
const _two = 'Mara lit the lamp. The wick would not take.';
const _three = 'By morning the harbour was empty.';
const _chapter = '$_one\n\n$_two\n\n$_three';

class _Server {
  String content = _chapter;
  int version = 1;
  List<String> heads = ['The boat', 'Mara', 'By morning'];
  final saves = <String>[];

  Map<String, dynamic> get doc => {
    'id': 'c1',
    'project_id': 'p',
    'kind': 'chapter',
    'filename': 'One.md',
    'version': version,
    'word_count': 23,
    'content': content,
    'created_at': '2026-09-01T10:00:00Z',
    'updated_at': '2026-09-01T10:00:00Z',
  };

  List<Scene> scenes() {
    final starts = [for (final (i, h) in heads.indexed) i == 0 ? 0 : content.indexOf(h)];
    return [
      for (var i = 0; i < starts.length; i++)
        Scene(
          id: 's$i',
          documentId: 'c1',
          position: i,
          start: starts[i],
          end: i + 1 < starts.length ? starts[i + 1] : content.length,
          title: i == 1 ? 'The lamp' : '',
        ),
    ];
  }

  Future<http.Response> answer(http.Request request) async {
    if (request.method == 'PUT' && request.url.path.endsWith('/documents/c1')) {
      content = (jsonDecode(request.body) as Map<String, dynamic>)['content'] as String;
      version++;
      saves.add(content);
      return http.Response(
        jsonEncode({'document': doc, ...doc}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    return http.Response('{}', 200, headers: {'content-type': 'application/json'});
  }
}

var _server = _Server();

class _Calls extends InlineEditCalls {
  @override
  Future<List<ThesaurusAlternative>> thesaurus(String projectId, SelectedText s) async => [
    const ThesaurusAlternative(word: 'lantern', sentence: 'Mara lit the lantern.', note: 'older'),
  ];
  @override
  Future<void> recordPick(String projectId, {required String before, required String after}) async {}
}

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [_Server().doc],
  'notes': <Object>[],
  'assets': <Object>[],
});

late EditorController _dictated;
OpenChapter? _menu;
int _backs = 0;

Future<void> _open(WidgetTester tester, {String quote = _three}) async {
  mirror.debugNewLine();
  // No documents folder, so no draft journal: the disk only moves in real time.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => null,
  );
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The save that leaving makes is this test's server's, not the next one's.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  _backs = 0;
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        inlineEditCallsProvider.overrideWithValue(_Calls()),
        chapterScenesProvider((projectId: 'p', documentId: 'c1')).overrideWith((ref) async => _server.scenes()),
        projectProvider('p').overrideWith((ref) async => _project),
        documentProvider((projectId: 'p', documentId: 'c1'))
            .overrideWith((ref) async => DocumentDto.fromJson(_server.doc)),
        bibleProvider('p').overrideWith((ref) async => BibleResponse.fromJson(const {'entities': <Object>[]})),
        accessProvider.overrideWith(
          (ref) async => AccessSnapshot(
            plan: Plan.free,
            capabilities: [
              Capability.fromJson({
                'id': 'apparition.inline_edit',
                'label': 'Inline edits',
                'granted': true,
                'required_plan': 'free',
              }),
            ],
          ),
        ),
        quotaProvider.overrideWith(
          (ref) async =>
              QuotaSnapshot.fromJson({'plan': 'free', 'period_end': '2027-01-04T00:00:00Z', 'features': <Object>[]}),
        ),
        editPassJobProvider((projectId: 'p', subject: 'c1')).overrideWith((ref) async => null),
        critiqueProvider((projectId: 'p', analysis: 'chapter', chapter: 'c1')).overrideWith(
          (ref) async => AnalysisRead.fromJson({
            'report': {
              'analysis': 'chapter',
              'generated_at': '2026-12-07T10:00:00Z',
              'chapter_count': 1,
              'overview': 'A strong chapter.',
              'sections': <Object>[],
              'margin_notes': [
                {'chapter': 'One.md', 'focus': 'ending', 'note': 'Stay here longer.', 'quote': quote},
              ],
              'chapters': ['One.md'],
            },
          }),
        ),
      ],
      child: MaterialApp(
        home: ProjectScope(
          projectId: 'p',
          child: Scaffold(
            body: ChapterEditor(
              projectId: 'p',
              documentId: 'c1',
              filename: 'One.md',
              typography: _project.project.typography,
              onBack: () => _backs++,
              onMenu: (open) => _menu = open,
              onDictate: (context, editor) async => _dictated = editor,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// Read out with the counts it holds.
final _scenesButton = find.bySemanticsLabel(RegExp('^Scenes of this chapter'));

TextField _page(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField));
String _text(WidgetTester tester) => _page(tester).controller!.text;

/// The page takes keystrokes once it was tapped.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.tapAt(tester.getTopLeft(find.byType(TextField)) + const Offset(30, 12));
  await tester.pump();
  await tester.enterText(find.byType(TextField), text);
}

Future<void> _pick(WidgetTester tester, String row) async {
  await tester.tap(_scenesButton);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(SceneRow, row));
  await tester.pumpAndSettle();
}

Future<void> _comment(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Add to this chapter'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Notes & characters'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Comments'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Go to the passage'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    debugServerBaseUrl = 'http://stand-in';
    return http.runWithClient(() async {
      await apiFetch('/warm', auth: false).then((_) {}, onError: (_) {});
    }, () => MockClient((request) => _server.answer(request)));
  });
  tearDownAll(() => debugServerBaseUrl = null);
  setUp(() => _server = _Server());

  testWidgets('a chapter in one scene, or none, has no scene list', (tester) async {
    _server.heads = ['The boat'];
    await _open(tester);
    expect(_scenesButton, findsNothing);
    expect(find.textContaining('SCENES'), findsNothing);
    expect(_text(tester), _chapter);
  });

  testWidgets('write in one scene, move to another, and back to every word', (tester) async {
    await _open(tester);
    expect(find.text('3 SCENES'), findsOneWidget);
    await _pick(tester, 'The lamp');
    expect(_text(tester), _two);
    expect(find.text('The lamp'), findsOneWidget);
    expect(find.text('9 WORDS'), findsOneWidget);

    await _type(tester, '$_two She tried again.');
    await tester.pump();
    expect(find.text('12 WORDS'), findsOneWidget);

    await _pick(tester, 'Scene 3');
    expect(_server.saves.last, '$_one\n\n$_two She tried again.\n\n$_three');
    expect(_text(tester), _three);
    await _type(tester, '$_three Gulls.');
    await tester.pump();

    await _pick(tester, 'The whole chapter');
    expect(_text(tester), '$_one\n\n$_two She tried again.\n\n$_three Gulls.');
    expect(find.text('One'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(_server.content, _text(tester));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the open part is the lit row', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    await tester.tap(_scenesButton);
    await tester.pumpAndSettle();
    final rows = tester.widgetList<SceneRow>(find.byType(SceneRow));
    expect(
      [for (final r in rows) (r.label, r.open)],
      [('The whole chapter', false), ('Scene 1', false), ('The lamp', true), ('Scene 3', false)],
    );
  });

  testWidgets('back leads to the whole chapter, then out', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    await tester.tap(find.bySemanticsLabel('Back to the whole chapter'));
    await tester.pumpAndSettle();
    expect((_text(tester), _backs), (_chapter, 0));

    await _pick(tester, 'The lamp');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect((_text(tester), _backs), (_chapter, 0));

    await tester.tap(find.bySemanticsLabel('Back to the chapters'));
    expect(_backs, 1);
  });

  testWidgets('undo takes back the scene it is in and nothing of another', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    // The field keeps its first undo step half a second after it appears.
    await tester.pump(const Duration(seconds: 1));
    await _type(tester, '$_two More.');
    await tester.pump(const Duration(seconds: 1));
    final undo = tester.state<UndoHistoryState<TextEditingValue>>(find.byType(UndoHistory<TextEditingValue>));
    undo.undo();
    await tester.pump(const Duration(seconds: 1));
    expect(_text(tester), _two);

    await _type(tester, '$_two More.');
    await tester.pump(const Duration(seconds: 1));
    await _pick(tester, 'Scene 3');
    tester.state<UndoHistoryState<TextEditingValue>>(find.byType(UndoHistory<TextEditingValue>)).undo();
    await tester.pump(const Duration(seconds: 1));
    expect(_text(tester), _three);
    await _pick(tester, 'The whole chapter');
    expect(_text(tester), '$_one\n\n$_two More.\n\n$_three');
  });

  testWidgets('a selected-text tool writes in the scene, and is taken back', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    final at = _two.indexOf('lamp');
    _page(tester).controller!.selection = TextSelection(baseOffset: at, extentOffset: at + 4);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thesaurus'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('lantern', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(_text(tester), startsWith('Mara lit the lantern.'));
    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    // Its answers are open again.
    expect(_text(tester), _two);
    await tester.tap(find.textContaining('lantern', findRichText: true).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back to the whole chapter'));
    await tester.pumpAndSettle();
    expect(_text(tester), _chapter.replaceFirst('lamp', 'lantern'));
  });

  testWidgets('a critique note in the open scene stays in it', (tester) async {
    await _open(tester, quote: 'The wick would not take.');
    await _pick(tester, 'The lamp');
    await _comment(tester);
    expect(_text(tester), _two);
    expect(_page(tester).controller!.selection.textInside(_two), 'The wick would not take.');
  });

  testWidgets('a critique note in another scene opens the chapter whole, on it', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    await _comment(tester);
    expect(_text(tester), _chapter);
    expect(_page(tester).controller!.selection.textInside(_chapter), _three);
  });

  testWidgets('an earlier version comes back over the whole chapter', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    await _type(tester, '$_two More.');
    await tester.tap(find.bySemanticsLabel('Chapter options'));
    expect(_menu!.text, '$_one\n\n$_two More.\n\n$_three');
    var back = false;
    unawaited(_menu!.restore('An older chapter.').then((_) => back = true));
    for (var i = 0; i < 20 && !back; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(back, isTrue);
    await tester.pumpAndSettle();
    expect(_text(tester), 'An older chapter.');
    expect(_server.content, 'An older chapter.');
  });

  testWidgets('dictation from a scene lands in it, seen on its page', (tester) async {
    await _open(tester);
    await _pick(tester, 'The lamp');
    _page(tester).controller!.selection = const TextSelection.collapsed(offset: _two.length);
    await tester.tap(find.bySemanticsLabel('Add to this chapter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    final anchor = DictationAnchor(_dictated)..open();
    anchor.insertDictation('She swore.');
    await tester.pumpAndSettle();
    expect(_text(tester), '$_two She swore.');
    await _pick(tester, 'Scene 1');
    anchor.insertDictation('Twice.');
    await tester.pumpAndSettle();
    expect(_text(tester), _one);
    await _pick(tester, 'The whole chapter');
    expect(_text(tester), '$_one\n\n$_two She swore. Twice.\n\n$_three');
  });
}
