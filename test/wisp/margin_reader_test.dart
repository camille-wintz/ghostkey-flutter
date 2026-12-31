import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/ds/tokens.dart';
import 'package:ghostkey/screens/wisp/critique/margin/margin_reader.dart';
import 'package:ghostkey/server/dto/wisp.dart';
import 'package:ghostkey/wisp/page_turner.dart';

const _filler =
    'The ferry came in low over the water, its lamps already lit, and nobody on the quay said a word about the hour. ';
final String _long = _filler * 14;
const _late = 'He knew she lied.';

final _pages = AnalysisPages.fromJson({
  'hidden_comments': 0,
  'book': {
    'unplaced': 1,
    'pages': [
      {
        'chapter': '07 The ferry.md',
        'blocks': [
          {'kind': 'heading', 'text': 'The ferry'},
          {'kind': 'paragraph', 'text': 'Wren counted the lamps twice.'},
          {'kind': 'paragraph', 'text': '$_long$_late'},
        ],
      },
      {
        'chapter': '07 The ferry.md',
        'blocks': [
          {'kind': 'paragraph', 'text': 'Nothing was said.', 'continued': true},
          {'kind': 'break', 'text': ''},
        ],
      },
      {
        'chapter': '07 The ferry.md',
        'blocks': [
          {'kind': 'paragraph', 'text': 'The rope went slack.'},
        ],
      },
    ],
    'comments': [
      {
        'chapter': '07 The ferry.md', 'focus': 'chapter_hook', 'note': 'A quiet way in.', 'quote': 'counted the lamps',
        'page': 0, 'at': {'block': 1, 'from': 5, 'to': 22},
      },
      {
        'chapter': '07 The ferry.md', 'focus': 'pov', 'note': 'Whose thought is this?', 'quote': _late,
        'page': 0, 'at': {'block': 2, 'from': _long.length, 'to': _long.length + _late.length},
      },
      {
        'chapter': '07 The ferry.md', 'focus': 'ending', 'note': 'It could land harder.', 'quote': 'The rope snapped.',
        'page': 2, 'at': null,
      },
    ],
  },
});

/// The words drawn on the accent wash, in every page built.
List<String> _lit(WidgetTester tester) {
  final out = <String>[];
  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    text.text.visitChildren((span) {
      if (span is TextSpan && span.text != null && span.style?.backgroundColor == Ds.accentMix(26)) out.add(span.text!);
      return true;
    });
  }
  return out;
}

void main() {
  test('the walk steps from note to note, and from a page without one to its neighbours', () {
    var t = PageTurner.open(_pages.book!);
    expect((t.page, t.active, t.prevNote, t.nextNote), (0, 0, null, 1));
    t = t.toPage(1);
    expect((t.active, t.prevNote, t.nextNote), (null, 1, 2));
    t = t.toNote(2);
    expect((t.page, t.nextNote, t.nextPage), (2, null, null));
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(360, 700)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: MarginReader(book: _pages.book!, hidden: 0, onReadAll: () {}))),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the picked note sits under the page with its passage lit and in view', (tester) async {
    await open(tester);
    expect(find.text('A quiet way in.'), findsOneWidget);
    expect(_lit(tester), ['counted the lamps']);

    await tester.tap(find.bySemanticsLabel('Next note'));
    await tester.pumpAndSettle();
    expect(find.text('Whose thought is this?'), findsOneWidget);
    expect(_lit(tester), [_late]);

    // At the end of a paragraph taller than the screen, and still on screen.
    final para = tester.renderObject<RenderParagraph>(find.textContaining(_late, findRichText: true));
    final start = _long.length + 1;
    final box = para.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: start + _late.length)).first;
    final y = para.localToGlobal(Offset(box.left, box.top)).dy;
    expect(y, inInclusiveRange(44, 700 - 700 * 0.36 - 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the arrows, a swipe and a passage all lead to the note', (tester) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Next page'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 2 of 3'), findsOneWidget);
    expect(find.text('Your editor read this page without a word.'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 3 of 3'), findsOneWidget);
    expect(find.text('On a passage since rewritten:'), findsOneWidget);
    expect(find.text('1 note was on a chapter no longer in the book.'), findsOneWidget);

    // Two pages back in one step.
    await tester.tap(find.bySemanticsLabel('Previous note'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Page 1 of 3'), findsOneWidget);
    expect(find.text('Whose thought is this?'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('counted the lamps'));
    await tester.pumpAndSettle();
    expect(find.text('A quiet way in.'), findsOneWidget);
  });

  testWidgets('it fits a phone on its side', (tester) async {
    await open(tester, size: const Size(740, 300));
    expect(tester.takeException(), isNull);
  });
}
