import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/rooms/room_visits.dart';
import 'package:ghostkey/rooms/rooms.dart';
import 'package:ghostkey/screens/project/project_root.dart';

void main() {
  late List<RoomKey> sent;
  late DateTime now;
  late bool offline;
  late RoomVisits visits;
  late GlobalKey<NavigatorState> nav;

  setUp(() {
    sent = [];
    now = DateTime.utc(2026, 12, 30, 23);
    offline = false;
    nav = GlobalKey();
    visits = RoomVisits(
      roomForRoute: roomForRoute,
      send: (room) async {
        sent.add(room);
        if (offline) throw Exception('offline');
      },
      now: () => now,
    );
  });

  Route<void> page([RouteSettings? settings]) =>
      MaterialPageRoute<void>(settings: settings, builder: (_) => const SizedBox());

  Future<void> pumpBook(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Navigator(key: nav, observers: [visits], onGenerateRoute: page),
    ),
  );

  test('every room is found from its own route', () {
    for (final key in RoomKey.values) {
      expect(roomForRoute(routeForRoom(key)), key);
    }
    expect(roomForRoute('/'), isNull);
    expect(roomForRoute(null), isNull);
  });

  testWidgets('a room reports once a day, and the home never does', (tester) async {
    await pumpBook(tester);
    expect(sent, isEmpty);

    nav.currentState!.pushNamed(routeForRoom(RoomKey.veil));
    await tester.pumpAndSettle();
    nav.currentState!.push(page());
    await tester.pumpAndSettle();
    nav.currentState!.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    nav.currentState!.pushNamed(routeForRoom(RoomKey.veil));
    await tester.pumpAndSettle();
    expect(sent, [RoomKey.veil]);
  });

  testWidgets('coming back the next day reports the room under the open page', (tester) async {
    await pumpBook(tester);
    nav.currentState!.pushNamed(routeForRoom(RoomKey.apparition));
    nav.currentState!.push(page());
    await tester.pumpAndSettle();

    visits.report();
    expect(sent, [RoomKey.apparition]);
    now = now.add(const Duration(hours: 2));
    visits.report();
    expect(sent, [RoomKey.apparition, RoomKey.apparition]);
  });

  testWidgets('a room swapped in for the whole stack is the one reported', (tester) async {
    await pumpBook(tester);
    nav.currentState!.pushNamed(routeForRoom(RoomKey.mara));
    await tester.pumpAndSettle();
    nav.currentState!.pushNamedAndRemoveUntil(routeForRoom(RoomKey.apparition), (route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(sent, [RoomKey.mara, RoomKey.apparition]);
  });

  testWidgets('a visit that did not land is sent again', (tester) async {
    await pumpBook(tester);
    offline = true;
    nav.currentState!.pushNamed(routeForRoom(RoomKey.wisp));
    await tester.pumpAndSettle();
    offline = false;
    visits.report();
    await tester.pump();
    visits.report();
    expect(sent, [RoomKey.wisp, RoomKey.wisp]);
  });
}
