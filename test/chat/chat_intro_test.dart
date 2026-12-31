import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/phantom/chat_intro.dart';
import 'package:ghostkey/server/dto/chat.dart';

// The empty chat's words and rows, laid out the way the
// thread does (chat_thread.dart): nothing overflows at any width, and the rows
// send what they say.

void main() {
  const sizes = {'narrow': Size(320, 640), 'phone': Size(390, 844), 'tablet': Size(1000, 700)};

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final mode in [null, ...ChatWorkMode.values]) {
      testWidgets('${mode?.name ?? 'the doors'} fit a $name', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_intro(mode));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a question goes as it reads', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(_intro(ChatWorkMode.manuscript, onPick: sent.add));
    final row = find.text('What are my writing crutches?');
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    expect(sent, ['What are my writing crutches?']);
  });
}

Widget _intro(ChatWorkMode? mode, {ValueChanged<String>? onPick}) => MaterialApp(
  home: Scaffold(
    body: CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ChatIntro(planning: false, mode: mode, onMode: (_) {}, onPick: onPick ?? (_) {}),
        ),
      ],
    ),
  ),
);
