import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/wisp/export_chapters_sheet.dart';
import 'package:ghostkey/screens/wisp/report_tools.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/ui/button.dart';
import 'package:ghostkey/wisp/chapter_span.dart';
import 'package:ghostkey/wisp/report_pdf.dart';

const _pdf = ReportPdf(bookTitle: 'The Lamp', name: 'Pacing', markdown: 'It climbs.');

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && (w.semanticLabel ?? w.label) == label);

void main() {
  late List<String> did;

  Future<void> show(
    WidgetTester tester, {
    VoidCallback? onLocked,
    ReportPdf? pdf = _pdf,
    Object? failure,
    bool word = false,
    bool low = false,
  }) async {
    did = [];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                if (low) const Spacer(),
                ReportTools(
                  projectId: 'p',
                  noteName: 'Pacing',
                  noteText: 'It climbs.',
                  pdf: () => pdf,
                  onLocked: onLocked,
                  word: word ? () async => did.add('word') : null,
                  save: (projectId, {required name, required text}) async {
                    if (failure != null) throw failure;
                    did.add('note $projectId $name: $text');
                  },
                  share: (report) async {
                    if (failure != null) throw failure;
                    did.add('pdf ${report.bookTitle} ${report.name}');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pick(WidgetTester tester, String way) async {
    await tester.tap(_button('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(way));
    await tester.pumpAndSettle();
  }

  testWidgets('a whole report is saved as a note and shared as a PDF', (tester) async {
    await show(tester);
    await pick(tester, 'Save as note');
    expect(_button('Saved to notes'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await pick(tester, 'Save as PDF');
    expect(did, ['note p Pacing: It climbs.', 'pdf The Lamp Pacing']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the Word file is offered only where there is one, on every plan', (tester) async {
    await show(tester);
    await tester.tap(_button('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Download DOCX with comments'), findsNothing);
    await tester.tapAt(const Offset(5, 590));
    await tester.pumpAndSettle();
    expect(find.text('Save as PDF'), findsNothing);

    var walls = 0;
    await show(tester, onLocked: () => walls++, word: true);
    await pick(tester, 'Download DOCX with comments');
    expect(did, ['word']);
    expect(walls, 0);
  });

  testWidgets('low on the page the menu opens above its button', (tester) async {
    await show(tester, word: true, low: true);
    await tester.tap(_button('Export'));
    await tester.pumpAndSettle();
    final button = tester.getRect(_button('Export'));
    expect(tester.getRect(find.text('Download DOCX with comments')).bottom, lessThan(button.top));
  });

  testWidgets('a preview has neither: both raise the wall', (tester) async {
    var walls = 0;
    await show(tester, onLocked: () => walls++);
    await pick(tester, 'Save as note');
    await pick(tester, 'Save as PDF');
    expect(walls, 2);
    expect(did, isEmpty);
  });

  testWidgets('a refusal is said under the button', (tester) async {
    await show(tester, failure: ServerError('render_unavailable', 503));
    await pick(tester, 'Save as PDF');
    expect(find.textContaining('The PDF could not be made'), findsOneWidget);
    expect(_button('Export'), findsOneWidget);
  });

  testWidgets('closing the question exports nothing', (tester) async {
    await show(tester, pdf: null);
    await pick(tester, 'Save as PDF');
    expect(did, isEmpty);
  });

  testWidgets('the chapters sheet gives back the run tapped, or the whole book', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ChapterSpan? span;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                span = await showExportChaptersSheet(context, chapters: [for (var i = 1; i <= 30; i++) 'Chapter $i']),
            child: const Text('open'),
          ),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    await open();
    await tester.tap(_button('Export every chapter'));
    await tester.pumpAndSettle();
    expect(span, (from: 0, to: 29));

    await open();
    await tester.tap(find.text('Chapter 4'));
    await tester.tap(find.text('Chapter 2'));
    await tester.pump();
    await tester.tap(_button('Export these chapters'));
    await tester.pumpAndSettle();
    expect(span, (from: 1, to: 3));
    expect(tester.takeException(), isNull);
  });
}
