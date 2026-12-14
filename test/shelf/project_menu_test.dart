import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/shelf/project_card.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/ui/button.dart';

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

// No server in a test: a delete that goes out comes back refused, which is
// how these tell that it was sent.
Future<List<String>> _pumpCard(WidgetTester tester) async {
  final opened = <String>[];
  final project = ProjectMeta.fromJson({
    'id': 'p',
    'name': 'Book',
    'title': 'Moth Season',
    'saved_prompts': <Object>[],
  });
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 160,
              child: ProjectCard(project: project, series: null, onPressed: () => opened.add(project.id)),
            ),
          ),
        ),
      ),
    ),
  );
  return opened;
}

void main() {
  testWidgets('the menu opens from its button and from a hold, never the book', (tester) async {
    final opened = await _pumpCard(tester);
    await tester.tap(find.bySemanticsLabel('Menu for Moth Season'));
    await tester.pumpAndSettle();
    expect(find.text('Delete project'), findsOneWidget);

    await tester.tapAt(const Offset(400, 20));
    await tester.pumpAndSettle();
    expect(find.text('Delete project'), findsNothing);

    await tester.longPress(find.text('Moth Season'));
    await tester.pumpAndSettle();
    expect(find.text('Delete project'), findsOneWidget);
    expect(opened, isEmpty);
  });

  testWidgets('cancelling the question sends nothing', (tester) async {
    await _pumpCard(tester);
    await tester.tap(find.bySemanticsLabel('Menu for Moth Season'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete project'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Moth Season?'), findsOneWidget);

    await tester.tap(_button('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Moth Season is still on your shelf'), findsNothing);
  });

  testWidgets('a delete that fails says the book is still there', (tester) async {
    final opened = await _pumpCard(tester);
    await tester.tap(find.bySemanticsLabel('Menu for Moth Season'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete project'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Moth Season is still on your shelf'), findsOneWidget);

    await tester.tap(_button('Got it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moth Season'));
    expect(opened, ['p']);
  });
}
