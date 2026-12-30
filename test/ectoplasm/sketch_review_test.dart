import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/ectoplasm/sketch_review.dart';
import 'package:ghostkey/server/dto/maps.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  testWidgets('a finished map is redrawn only once its changes are listed', (tester) async {
    final drawn = <(bool, String)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SketchReview(
            check: const MapSketchCheck(sketchItemId: 's1', turned: 0, finished: true, missing: []),
            photo: _pixel,
            onDraw: (keep, _, changes) => drawn.add((keep, changes)),
          ),
        ),
      ),
    );
    await tester.tap(find.text('REDRAW IT WITH CHANGES'));
    await tester.pump();
    expect(find.text('What should change?'), findsOneWidget);

    await tester.tap(find.text('REDRAW IT WITH THESE CHANGES'), warnIfMissed: false);
    expect(drawn, isEmpty);

    await tester.enterText(find.byType(TextField), ' Add a bridge ');
    await tester.pump();
    await tester.tap(find.text('REDRAW IT WITH THESE CHANGES'));
    expect(drawn, [(false, 'Add a bridge')]);

    await tester.tap(find.text('BACK'));
    await tester.pump();
    await tester.tap(find.text('USE THIS MAP'));
    expect(drawn.last, (true, ''));
  });
}
