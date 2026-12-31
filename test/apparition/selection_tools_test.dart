import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/quota_refusals.dart';
import 'package:ghostkey/chat/review/providers.dart';
import 'package:ghostkey/inline_edit/inline_edit.dart';
import 'package:ghostkey/inline_edit/selected_text.dart';
import 'package:ghostkey/screens/apparition/chapter_editor.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/inline_edit.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/server/providers.dart';

// The selection's tools in the chapter being written: offered in the format
// bar, answered in the tray over it, put in the page and taken back. A phone
// is still the proof, above all for Android's own menu beside them.

final _chapter = [
  'Mara said nothing. The lamp went out before dawn. She ran home.',
  for (var i = 0; i < 60; i++) 'Paragraph $i says very little about the river, at some length.',
  'The last line of all.',
].join('\n\n');

const _passage = 'The lamp went out before dawn.';

Map<String, dynamic> get _doc => {
  'id': 'c1',
  'project_id': 'p',
  'kind': 'chapter',
  'filename': 'One.md',
  'version': 1,
  'word_count': 1200,
  'content': _chapter,
  'created_at': '2026-09-01T10:00:00Z',
  'updated_at': '2026-09-01T10:00:00Z',
};

final _project = ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [_doc],
  'notes': <Object>[],
  'assets': <Object>[],
});

class _Calls extends InlineEditCalls {
  int rephrases = 0;
  Completer<List<String>> versions = Completer();

  @override
  Future<List<String>> rephrase(String projectId, SelectedText s, {List<String>? shown}) {
    rephrases++;
    if (shown != null) versions = Completer();
    return versions.future;
  }

  @override
  Future<List<ThesaurusAlternative>> thesaurus(String projectId, SelectedText s) async => [
    const ThesaurusAlternative(word: 'lantern', sentence: 'The lantern went out before dawn.', note: 'older'),
  ];

  @override
  Future<void> recordPick(String projectId, {required String before, required String after}) async {}
}

Future<_Calls> _open(WidgetTester tester, {bool granted = true, int? creditsLeft}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = _Calls();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        inlineEditCallsProvider.overrideWithValue(calls),
        projectProvider('p').overrideWith((ref) async => _project),
        documentProvider((projectId: 'p', documentId: 'c1')).overrideWith((ref) async => DocumentDto.fromJson(_doc)),
        bibleProvider('p').overrideWith(
          (ref) async => BibleResponse.fromJson(const {
            'bible': {
              'entities': [
                {'id': 'e', 'key': 'mara', 'type': 'character', 'name': 'Mara'},
              ],
            },
          }),
        ),
        accessProvider.overrideWith(
          (ref) async => AccessSnapshot(
            plan: Plan.free,
            capabilities: [
              Capability.fromJson({
                'id': 'apparition.inline_edit',
                'label': 'Inline edits',
                'granted': granted,
                'required_plan': 'basic',
              }),
            ],
          ),
        ),
        quotaProvider.overrideWith(
          (ref) async => QuotaSnapshot.fromJson({
            'plan': 'free',
            'period_end': '2027-01-04T00:00:00Z',
            'features': [
              {'feature': 'inline_edit', 'label': 'Inline edits', 'pool': 'credits'},
              {
                'feature': 'credits',
                'label': 'Credits',
                'allowance': 50,
                'remaining': creditsLeft ?? 50,
                'unit': 'credits',
              },
            ],
          }),
        ),
        editPassJobProvider((projectId: 'p', subject: 'c1')).overrideWith((ref) async => null),
      ],
      child: MaterialApp(
        home: ProjectScope(
          projectId: 'p',
          child: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                ref.watch(quotaProvider);
                return ChapterEditor(
                  projectId: 'p',
                  documentId: 'c1',
                  filename: 'One.md',
                  typography: _project.project.typography,
                  onBack: () {},
                  onMenu: (_) {},
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

TextEditingController _page(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!;

Future<void> _select(WidgetTester tester, String passage) async {
  final page = _page(tester);
  final at = page.text.indexOf(passage);
  page.selection = TextSelection(baseOffset: at, extentOffset: at + passage.length);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a passage is rephrased, picked, undone and picked again', (tester) async {
    final calls = await _open(tester);
    expect(find.text('Rephrase'), findsNothing);
    expect(find.textContaining(' words'), findsWidgets);

    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    await tester.pump();
    expect(find.text('Rephrasing…'), findsOneWidget);
    expect(find.text('Rephrase'), findsNothing);
    calls.versions.complete(['Dark came.', 'By dawn the lamp was dead.']);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Add to this chapter'), findsNothing);
    // The selection stands while the answers are read.
    expect(_page(tester).selection.textInside(_page(tester).text), _passage);

    await tester.tap(find.text('Dark came.'));
    await tester.pumpAndSettle();
    expect(_page(tester).text, _chapter.replaceFirst(_passage, 'Dark came.'));
    expect(find.text('More versions'), findsNothing);

    await tester.tap(find.text('UNDO'));
    await tester.pumpAndSettle();
    expect(_page(tester).text, _chapter);
    expect(find.text('Dark came.'), findsOneWidget);
    expect(calls.rephrases, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one word gets the thesaurus, its sentence shown with the swap in bold', (tester) async {
    await _open(tester);
    await _select(tester, 'lamp');
    expect(find.text('Rephrase'), findsNothing);
    await tester.tap(find.text('Thesaurus'));
    await tester.pumpAndSettle();
    expect(find.text('older'), findsOneWidget);
    await tester.tap(find.textContaining('lantern', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(_page(tester).text, _chapter.replaceFirst('lamp', 'lantern'));
  });

  testWidgets('the keyboard\'s undo takes the pick back in one step', (tester) async {
    final calls = await _open(tester);
    await tester.pump(const Duration(seconds: 1));
    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    calls.versions.complete(['Dark came.']);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark came.'));
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(_page(tester).text, _chapter);
  });

  testWidgets('a chapter that changed while the answer was away is left alone, and says so', (tester) async {
    final calls = await _open(tester);
    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    await tester.pump();
    final page = _page(tester);
    final changed = '${page.text} More.';
    page.value = page.value.copyWith(text: changed);
    calls.versions.complete(['Dark came.']);
    await tester.pumpAndSettle();
    expect(find.text('Dark came.'), findsNothing);
    expect(find.text('The text changed since. Ask again.'), findsOneWidget);
    expect(page.text, changed);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('scrolling to the end asks for more; a refusal says why and keeps the text', (tester) async {
    final calls = await _open(tester);
    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    calls.versions.complete([for (var i = 0; i < 5; i++) 'Version $i, ${'which runs on for a while ' * 6}']);
    await tester.pumpAndSettle();
    expect(calls.rephrases, 1);
    await tester.drag(find.textContaining('Version 0'), const Offset(0, -2000));
    await tester.pump();
    expect(calls.rephrases, 2);
    expect(find.text('Writing more…'), findsOneWidget);
    calls.versions.completeError(ServerError('rate_limited', 429));
    await tester.pumpAndSettle();
    expect(find.text('Too many attempts. Wait a moment and try again.'), findsOneWidget);
    expect(_page(tester).text, _chapter);
  });

  testWidgets('a name in the selection keeps its chip beside the tools', (tester) async {
    await _open(tester);
    await _select(tester, 'Mara');
    expect(find.bySemanticsLabel(RegExp('^Open Mara')), findsOneWidget);
    expect(find.text('Thesaurus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a passage at the page\'s foot stays in sight over the tray', (tester) async {
    final calls = await _open(tester);
    final scroll = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!;
    final before = scroll.offset;
    // The last paragraph whose text is above the format bar.
    await _select(tester, 'Paragraph 9 says very little');
    await tester.tap(find.text('Rephrase'));
    calls.versions.complete([for (var i = 0; i < 5; i++) 'Version $i, ${'which runs on for a while ' * 6}']);
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(before));
  });

  testWidgets('a plan without the tools is told which one has them, and nothing is asked', (tester) async {
    final calls = await _open(tester, granted: false);
    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    await tester.pumpAndSettle();
    expect(find.text('NOT ON YOUR PLAN'), findsOneWidget);
    expect(calls.rephrases, 0);
  });

  testWidgets('a spent week is said before the call', (tester) async {
    final reports = <QuotaRefusalReport>[];
    final heard = quotaRefusals.listen(reports.add);
    addTearDown(heard.cancel);
    final calls = await _open(tester, creditsLeft: 0);
    await _select(tester, _passage);
    await tester.tap(find.text('Rephrase'));
    await tester.pumpAndSettle();
    expect(reports.single.feature, 'credits');
    expect(calls.rephrases, 0);
  });
}
