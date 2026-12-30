import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/ectoplasm/maps.dart';
import 'package:ghostkey/rooms/rooms.dart';
import 'package:ghostkey/screens/ectoplasm/ectoplasm_screen.dart';
import 'package:ghostkey/screens/project/project_root.dart';
import 'package:ghostkey/screens/veil/veil_screen.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/server/dto/maps.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/server/providers.dart';
import 'package:ghostkey/veil/providers.dart';

// The maps as a room of their own, over fixed reads: Veil's plus leads to it
// and back from it is Veil. A phone is still the proof.

Widget host() => ProviderScope(
  overrides: [
    projectProvider('p').overrideWith((ref) => Completer<ProjectFull>().future),
    bibleProvider('p').overrideWith((ref) async => BibleResponse.fromJson(const {})),
    accessProvider.overrideWith((ref) => throw UnimplementedError()),
    mapsProvider('p').overrideWith((ref) async => const <MapSummary>[]),
  ],
  child: ProjectScope(
    projectId: 'p',
    child: MaterialApp(
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => settings.name == EctoplasmScreen.route ? const EctoplasmScreen() : const VeilScreen(),
      ),
    ),
  ),
);

/// A push and the room built behind it. The spinners never settle.
Future<void> arrive(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  test('the room opens on its own route', () {
    expect(routeForRoom(RoomKey.ectoplasm), EctoplasmScreen.route);
    expect(roomFor(RoomKey.ectoplasm).capability, 'room.ectoplasm');
  });

  testWidgets("Veil's plus opens Ectoplasm, and back is Veil", (tester) async {
    await tester.pumpWidget(host());
    await arrive(tester);
    await tester.tap(find.bySemanticsLabel('Add to your world'));
    await arrive(tester);
    await tester.tap(find.text('Maps'));
    await arrive(tester);
    expect(find.text('Uncharted, for now'), findsOneWidget);
    expect(find.byType(EctoplasmScreen), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await arrive(tester);
    expect(find.byType(EctoplasmScreen), findsNothing);
    expect(find.bySemanticsLabel('Add to your world'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
