import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/mara/plot_landing.dart';

// Mara before the first plot: what each way in does, and a beat that is sent
// once and keeps its words.

void main() {
  Future<void> show(
    WidgetTester tester, {
    VoidCallback? onFind,
    VoidCallback? onBoards,
    Future<void> Function(String)? onBeat,
  }) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlotLanding(
            book: 'The Tide Clock',
            findLabel: 'Find the beats in my draft',
            onFind: onFind,
            seriesLabel: 'Plot your series',
            onSeries: () {},
            onBeatSheet: () {},
            onTalk: () {},
            onBoards: onBoards ?? () {},
            onBack: () {},
            onBeat: onBeat ?? (_) async {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('every way in is there, and the bar opens the boards', (tester) async {
    var found = 0;
    var boards = 0;
    await show(tester, onFind: () => found++, onBoards: () => boards++);
    expect(find.text('Start from a beat sheet'), findsOneWidget);
    expect(find.text('Talk it out in PhantomMemory'), findsOneWidget);
    expect(find.text('Plot your series'), findsOneWidget);
    await tester.tap(find.text('Find the beats in my draft'));
    await tester.tap(find.bySemanticsLabel('All boards'));
    expect(find.bySemanticsLabel('Dictate'), findsOneWidget);
    expect((found, boards), (1, 1));
  });

  testWidgets('a beat is sent once, and keeps its words when it did not go', (tester) async {
    final sent = <String>[];
    final going = Completer<void>();
    await show(
      tester,
      onBeat: (beat) {
        sent.add(beat);
        return going.future;
      },
    );
    await tester.enterText(find.byType(TextField), '  The clock stops ');
    await tester.tap(find.bySemanticsLabel('Send'));
    await tester.pump();
    expect(find.bySemanticsLabel('Send'), findsNothing);
    going.complete();
    await tester.pump();
    expect(sent, ['The clock stops']);
    expect(find.bySemanticsLabel('Send'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isNotEmpty);
  });
}
