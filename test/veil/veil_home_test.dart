import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/veil/entity_screen.dart';
import 'package:ghostkey/screens/veil/veil_kind_screen.dart';
import 'package:ghostkey/screens/veil/veil_screen.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/veil/providers.dart';

// Veil's front page over a fixed bible: a picture per kind, each leading to
// that kind alone, and one search over all of them.

Map<String, Object?> _card(String name, String type) => {
  'id': 'id-$name',
  'key': name.toLowerCase(),
  'type': type,
  'name': name,
  'extracted_name': name,
  'origin': 'user',
};

final _bible = BibleResponse.fromJson({
  'bible': {
    'series_id': 's',
    'entities': [_card('Ada', 'character'), _card('Adriatic', 'place'), _card('Old Tongue', 'language')],
  },
});

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 964);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        projectProvider('p').overrideWith((ref) => throw UnimplementedError()),
        bibleProvider('p').overrideWith((ref) async => _bible),
        dossiersProvider('p').overrideWith((ref) async => const <String, Dossier>{}),
        accessProvider.overrideWith((ref) => throw UnimplementedError()),
      ],
      child: MaterialApp(
        builder: (context, child) => ProjectScope(projectId: 'p', child: child!),
        home: const VeilScreen(),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Pushes a kind's door, scrolled to if it is under the fold.
Future<void> _enter(WidgetTester tester, String kind) async {
  await tester.ensureVisible(find.text(kind));
  await tester.tap(find.text(kind));
  await _settle(tester);
}

void main() {
  testWidgets('a kind with no cards says so, and offers the first one', (tester) async {
    await _open(tester);
    await _enter(tester, 'Creatures & peoples');
    expect(find.text('Nothing stirring yet'), findsOneWidget);
    expect(find.text('FIND THEM IN MY MANUSCRIPT'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('ADD A CREATURE OR PEOPLE'));
    await _settle(tester);
    expect(find.text('ADD CREATURE OR PEOPLE'), findsOneWidget);
  });

  testWidgets('an empty kind scrolls on a short phone rather than overflowing', (tester) async {
    await _open(tester);
    tester.view.physicalSize = const Size(320, 480);
    await _settle(tester);
    await _enter(tester, 'Terms');
    await tester.ensureVisible(find.text('FIND THEM IN MY MANUSCRIPT'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every kind has its door, and a door opens that kind alone', (tester) async {
    await _open(tester);
    for (final name in [
      'Characters', 'Places', 'Magic', 'Creatures & peoples', 'Organizations', 'Languages', 'Terms', //
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }

    await tester.tap(find.text('Languages'));
    await _settle(tester);
    expect(find.byType(VeilKindScreen), findsOneWidget);
    expect(find.text('1 language'), findsOneWidget);
    expect(find.text('Old Tongue'), findsWidgets);
    expect(find.text('Ada'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the search answers across kinds, and clearing it brings the doors back', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField), 'ad');
    await _settle(tester);
    expect(find.text('Magic'), findsNothing);
    expect(find.text('Ada'), findsWidgets);
    expect(find.text('Adriatic'), findsWidgets);
    expect(find.text('Old Tongue'), findsNothing);

    // The field is the same one, still being typed in.
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField), '');
    await _settle(tester);
    expect(find.text('Magic'), findsOneWidget);
    expect(find.byType(EntityScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
