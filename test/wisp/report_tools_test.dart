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

  Future<void> show(WidgetTester tester, {VoidCallback? onLocked, ReportPdf? pdf = _pdf, Object? failure}) async {
    did = [];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ReportTools(
              projectId: 'p',
              noteName: 'Pacing',
              noteText: 'It climbs.',
              pdf: () => pdf,
              onLocked: onLocked,
              save: (projectId, {required name, required text}) async {
                if (failure != null) throw failure;
                did.add('note $projectId $name: $text');
              },
              share: (report) async {
                if (failure != null) throw failure;
                did.add('pdf ${report.bookTitle} ${report.name}');
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('a whole report is saved as a note and shared as a PDF', (tester) async {
    await show(tester);
    await tester.tap(_button('Save as note'));
    await tester.pump();
    expect(_button('Saved to notes'), findsOneWidget);
    // A second tap while it says so makes no second note.
    await tester.tap(_button('Saved to notes'));
    await tester.pump(const Duration(seconds: 2));
    expect(_button('Save as note'), findsOneWidget);
    await tester.tap(_button('Export PDF'));
    await tester.pump();
    expect(did, ['note p Pacing: It climbs.', 'pdf The Lamp Pacing']);
  });

  testWidgets('a preview has neither: both raise the wall', (tester) async {
    var walls = 0;
    await show(tester, onLocked: () => walls++);
    await tester.tap(_button('Save as note'));
    await tester.tap(_button('Export PDF'));
    await tester.pump();
    expect(walls, 2);
    expect(did, isEmpty);
  });

  testWidgets('a refusal is said under the buttons', (tester) async {
    await show(tester, failure: ServerError('render_unavailable', 503));
    await tester.tap(_button('Export PDF'));
    await tester.pump();
    expect(find.textContaining('The PDF could not be made'), findsOneWidget);
    expect(_button('Export PDF'), findsOneWidget);
  });

  testWidgets('closing the question exports nothing', (tester) async {
    await show(tester, pdf: null);
    await tester.tap(_button('Export PDF'));
    await tester.pump();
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
