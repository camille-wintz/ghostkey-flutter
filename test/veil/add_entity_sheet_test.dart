import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/veil/add_entity_sheet.dart';
import 'package:ghostkey/screens/veil/veil_type_tab.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/veil/providers.dart';

void main() {
  Future<void> open(WidgetTester tester, BibleEntityType? type) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bibleProvider('p').overrideWith((ref) => throw StateError('no bible'))],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAddEntitySheet(context, projectId: 'p', type: type),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a known kind is not asked again', (tester) async {
    await open(tester, BibleEntityType.place);
    expect(find.byType(VeilTypeTab), findsNothing);
    expect(find.text('ADD PLACE'), findsOneWidget);
  });

  testWidgets('an unknown kind is picked in the sheet', (tester) async {
    await open(tester, null);
    expect(find.byType(VeilTypeTab), findsNWidgets(BibleEntityType.values.length));
  });
}
