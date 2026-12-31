import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/chat/review/providers.dart';
import 'package:ghostkey/screens/apparition/chapter_comment_card.dart';
import 'package:ghostkey/screens/apparition/chapter_editor.dart';
import 'package:ghostkey/screens/apparition/providers.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/billing.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/dto/wisp.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/wisp/providers.dart';

// A chapter's critique read from the page being written: the door in the
// "Notes & characters" sheet, the comments, and the passage one leads to. A phone
// is still the proof.

const _passage = 'The lamp went out before she reached the ferry.';

/// Long enough that the passage starts far below the fold.
final _chapter = [
  for (var i = 0; i < 80; i++) 'Paragraph $i says very little about the river, at some length.',
  _passage,
  for (var i = 80; i < 120; i++) 'Paragraph $i says very little about the river, at some length.',
].join('\n\n');

Map<String, dynamic> _doc([String kind = 'chapter']) => {
  'id': 'c1',
  'project_id': 'p',
  'kind': kind,
  'filename': 'One.md',
  'version': 1,
  'word_count': 1200,
  'content': _chapter,
  'created_at': '2026-09-01T10:00:00Z',
  'updated_at': '2026-09-01T10:00:00Z',
};

ProjectFull _project(String kind) => ProjectFull.fromJson({
  'project': {'id': 'p', 'name': 'Book', 'title': 'Book', 'active_draft_id': 'd1', 'saved_prompts': <Object>[]},
  'draft': {'id': 'd1', 'name': 'First draft', 'version': 1},
  'chapters': [if (kind == 'chapter') _doc()],
  'notes': [if (kind == 'note') _doc('note')],
  'assets': <Object>[],
});

Map<String, dynamic> _note(String focus, String note, String? quote) => {
  'chapter': 'One.md',
  'focus': focus,
  'note': note,
  'quote': quote,
};

AnalysisRead _read(List<Map<String, dynamic>>? notes, {bool cut = false}) => AnalysisRead.fromJson({
  'report': notes == null
      ? null
      : {
          'analysis': 'chapter',
          'generated_at': '2026-12-07T10:00:00Z',
          'chapter_count': 1,
          'overview': 'A strong chapter.',
          'sections': <Object>[],
          'margin_notes': notes,
          'chapters': ['One.md'],
        },
  'preview': cut ? {'hidden_words': 900, 'hidden_units': 4} : null,
});

Future<void> _open(WidgetTester tester, AnalysisRead read, {String kind = 'chapter'}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        projectProvider('p').overrideWith((ref) async => _project(kind)),
        documentProvider((projectId: 'p', documentId: 'c1'))
            .overrideWith((ref) async => DocumentDto.fromJson(_doc(kind))),
        bibleProvider('p').overrideWith((ref) async => BibleResponse.fromJson(const {'entities': <Object>[]})),
        accessProvider.overrideWith((ref) async => const AccessSnapshot(plan: Plan.free, capabilities: [])),
        editPassJobProvider((projectId: 'p', subject: 'c1')).overrideWith((ref) async => null),
        critiqueProvider((projectId: 'p', analysis: 'chapter', chapter: 'c1')).overrideWith((ref) async => read),
      ],
      child: MaterialApp(
        home: ProjectScope(
          projectId: 'p',
          child: Scaffold(
            body: ChapterEditor(
              projectId: 'p',
              documentId: 'c1',
              filename: 'One.md',
              typography: _project(kind).project.typography,
              onBack: () {},
              onMenu: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel('Add to this chapter'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Notes & characters'));
  await tester.pumpAndSettle();
}

TextField _page(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField));

void main() {
  testWidgets('a comment closes the sheet and lands on its passage, with the keyboard down', (tester) async {
    await _open(tester, _read([_note('rhythm', 'This is the turn. Let it breathe.', _passage)]));
    expect(find.text('One note from the critique'), findsOneWidget);

    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();
    expect(find.text('RHYTHM'), findsOneWidget);
    expect(find.text('This is the turn. Let it breathe.'), findsOneWidget);

    await tester.tap(find.text('Go to the passage'));
    await tester.pumpAndSettle();
    expect(find.byType(ChapterCommentCard), findsNothing);
    final page = _page(tester);
    expect(page.controller!.selection.textInside(page.controller!.text), _passage);
    expect(page.readOnly, isTrue);
    final scroll = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!;
    expect(scroll.offset, greaterThan(500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a passage the author rewrote is said to be gone, and leads nowhere', (tester) async {
    await _open(
      tester,
      _read([
        _note('pov', 'Whose thought is this?', 'He knew that she had lied about the boat.'),
        _note('ending', 'It stops a beat early.', null),
      ]),
    );
    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();

    expect(find.text("This passage isn't in the chapter any more."), findsOneWidget);
    expect(find.text('On the chapter as a whole'), findsOneWidget);
    expect(find.text('Go to the passage'), findsNothing);
    await tester.tap(find.text('Whose thought is this?'));
    await tester.pumpAndSettle();
    expect(find.byType(ChapterCommentCard), findsNWidgets(2));
  });

  testWidgets('back from the comments is the sheet they were opened from', (tester) async {
    await _open(tester, _read([_note('pov', 'Whose thought is this?', null)]));
    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back').last);
    await tester.pumpAndSettle();
    expect(find.text('NOTES & CHARACTERS'), findsOneWidget);
    expect(find.text('IN THIS CHAPTER'), findsOneWidget);
  });

  testWidgets('a critique with nothing in the margins says where its report is', (tester) async {
    await _open(tester, _read([]));
    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();
    expect(find.text("The critique's report is in Wisp."), findsOneWidget);

    await tester.tap(find.text('OPEN THE CRITIQUE'));
    await tester.pumpAndSettle();
    expect(find.text('Chapter 1'), findsOneWidget);
    expect(find.text('A strong chapter.'), findsOneWidget);
  });

  testWidgets('a preview says the critique has more, and which plan opens it', (tester) async {
    await _open(tester, _read([_note('pov', 'Whose thought is this?', null)], cut: true));
    await tester.tap(find.text('Comments'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Read it all'));
    await tester.tap(find.text('Read it all'));
    await tester.pumpAndSettle();
    expect(find.text('NOT ON YOUR PLAN'), findsOneWidget);
  });

  testWidgets('a chapter nobody critiqued has only its names', (tester) async {
    await _open(tester, _read(null));
    expect(find.text('Comments'), findsNothing);
    expect(find.textContaining('IN THIS CHAPTER'), findsOneWidget);
  });

  testWidgets('a note is not a chapter: no critique is asked for', (tester) async {
    await _open(tester, _read([_note('pov', 'Whose thought is this?', null)]), kind: 'note');
    expect(find.text('Comments'), findsNothing);
  });
}
