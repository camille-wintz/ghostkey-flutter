import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/wisp/critique/critique_report.dart';
import 'package:ghostkey/server/dto/wisp.dart';

void main() {
  testWidgets('a chapter critique lays out at phone width, problems first, fits folded', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final read = AnalysisRead.fromJson({
      'report': {
        'analysis': 'chapter',
        'generated_at': '2026-12-07T10:00:00Z',
        'chapter_count': 1,
        'overview': 'A strong chapter.\n\nThe close could land harder.',
        'sections': [
          {
            'focus': 'chapter_hook',
            'reading': 'It opens mid-motion.',
            'works': ['The first line'],
            'checks': [{'label': 'First line', 'finding': 'Lands', 'status': 'fits'}],
            'suggestions': <String>[],
          },
          {
            'focus': 'pov',
            'reading': 'The point of view slips twice.',
            'works': <String>[],
            'checks': [{'label': 'Head-hop', 'finding': 'In the ferry scene', 'status': 'flag'}],
            'suggestions': ['Stay with Wren'],
          },
        ],
        'margin_notes': [
          {'chapter': '07 The ferry.md', 'focus': 'pov', 'note': 'Whose thought is this?', 'quote': 'He knew she lied.'},
        ],
        'chapters': ['07 The ferry.md'],
      },
      'preview': null,
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ListView(padding: const EdgeInsets.all(20), children: [CritiqueReport(read: read)])),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('LOOK AT THIS FIRST'), findsOneWidget);
    expect(find.text('Read it all'), findsOneWidget);
    final pov = tester.getTopLeft(find.text('Point of view')).dy;
    final hook = tester.getTopLeft(find.text("The chapter's first lines")).dy;
    expect(pov, lessThan(hook));

    await tester.ensureVisible(find.text('Read it all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read it all'));
    await tester.pump();
    expect(find.text('Read it all'), findsNothing);
    expect(find.text('The first line'), findsOneWidget);
  });
}
