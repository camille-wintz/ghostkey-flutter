import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/wisp/chapter_outline_card.dart';
import 'package:ghostkey/server/dto/wisp.dart';

void main() {
  Future<void> show(WidgetTester tester, Map<String, dynamic> chapter, int index) => tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Material(
          child: SingleChildScrollView(
            child: ChapterOutlineCard(chapter: ChapterOutline.fromJson(chapter), index: index, isLast: false),
          ),
        ),
      ),
    ),
  );

  testWidgets('a chapter carries its number', (tester) async {
    await show(tester, {'chapter': 'Shore.md', 'summary': 'She lands.', 'element': null}, 1);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('CHAPTER 2'), findsOneWidget);
    expect(find.text('Shore'), findsOneWidget);
  });

  testWidgets('a Part title goes by its own name, with no number', (tester) async {
    await show(tester, {'chapter': 'Part One.md', 'summary': '', 'element': 'part_title'}, 1);
    expect(find.text('2'), findsNothing);
    expect(find.text('PART TITLE'), findsOneWidget);
    expect(find.text('Part One'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
