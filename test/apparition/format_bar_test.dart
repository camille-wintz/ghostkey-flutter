import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/words.dart';
import 'package:ghostkey/screens/apparition/format_bar.dart';
import 'package:ghostkey/server/dto/bible.dart';

void main() {
  testWidgets('the name under the caret stands in the bar beside the count, and opens', (tester) async {
    tester.view.physicalSize = const Size(440, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final name = ValueNotifier<BibleEntity?>(null);
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: FormatBar(
            active: ValueNotifier((bold: false, italic: false)),
            words: ValueNotifier(123456),
            onBold: () {},
            onItalic: () {},
            name: name,
            onName: (e) => opened.add(e.key),
          ),
        ),
      ),
    );
    expect(find.text('${formatWords(123456)} words'), findsOneWidget);

    // Longer than there is room for: cut, never pushed over the count.
    name.value = BibleEntity.fromJson({
      'id': 'e',
      'key': 'long',
      'type': 'place',
      'name': 'the drowned harbour below the northern fort',
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('${formatWords(123456)} words'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Open The Drowned')));
    expect(opened, ['long']);

    // No room to read it: it stays away.
    tester.view.physicalSize = const Size(320, 640);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp('^Open')), findsNothing);
    tester.view.physicalSize = const Size(440, 640);
    await tester.pump();

    name.value = null;
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('^Open')), findsNothing);
  });
}
