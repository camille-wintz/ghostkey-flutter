import 'package:flutter/widgets.dart';

import 'rooms.dart';

/// Reports the room the author is in, once a room per UTC day — the phone's
/// half of the desk's `useRoomVisitReport` (ghost-key
/// src/shared/analytics/roomVisit.ts).
///
/// It watches the open book's navigator, so a room reports however it was
/// reached. A page pushed over a room has no room of its own and counts as the
/// room beneath it; the project home is no room and reports nothing.
class RoomVisits extends NavigatorObserver {
  RoomVisits({required this.roomForRoute, required this.send, this.now = DateTime.now});

  final RoomKey? Function(String? routeName) roomForRoute;
  final Future<void> Function(RoomKey room) send;
  final DateTime Function() now;

  final _stack = <Route<dynamic>>[];
  final _reported = <(String, RoomKey)>{};

  RoomKey? get _current {
    for (final route in _stack.reversed) {
      final room = roomForRoute(route.settings.name);
      if (room != null) return room;
    }
    return null;
  }

  /// Also called when the app comes back to the front: a phone left in one
  /// room overnight is a visit on the new day, with no navigation to say so.
  void report() {
    final room = _current;
    if (room == null) return;
    final visit = (now().toUtc().toIso8601String().substring(0, 10), room);
    if (!_reported.add(visit)) return;
    // Never awaited: the room is already opening, and `apiFetch` logs a
    // failure. A visit that did not land is sent again at the next chance.
    send(room).catchError((Object _) {
      _reported.remove(visit);
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.add(route);
    report();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    report();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    report();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final at = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (at != -1) _stack.removeAt(at);
    if (newRoute != null) _stack.insert(at == -1 ? _stack.length : at, newRoute);
    report();
  }
}
