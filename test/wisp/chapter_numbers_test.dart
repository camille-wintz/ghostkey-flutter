import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/wisp/critique/chapter_numbers.dart';

void main() {
  Widget strip({required int count, required int picked, ValueChanged<int>? onPick}) => MaterialApp(
    home: Center(
      child: SizedBox(
        width: 320,
        child: ChapterNumbers(count: count, picked: picked, onPick: onPick ?? (_) {}, onAll: () {}),
      ),
    ),
  );

  testWidgets('opens with the picked chapter in view, and scrolls to the others', (tester) async {
    int? picked;
    await tester.pumpWidget(strip(count: 32, picked: 15, onPick: (i) => picked = i));
    expect(find.text('16').hitTestable(), findsOneWidget);
    expect(find.text('1'), findsNothing);
    expect(find.text('All').hitTestable(), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(2000, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    expect(picked, 0);
    expect(find.text('All').hitTestable(), findsOneWidget);
  });

  testWidgets('follows a chapter picked from the list', (tester) async {
    await tester.pumpWidget(strip(count: 32, picked: 0));
    await tester.pumpWidget(strip(count: 32, picked: 31));
    await tester.pumpAndSettle();
    expect(find.text('32').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short book keeps All beside its last number', (tester) async {
    await tester.pumpWidget(strip(count: 2, picked: 0));
    expect(tester.getTopLeft(find.text('All')).dx - tester.getTopRight(find.text('2')).dx, lessThan(60));
  });
}
