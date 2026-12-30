import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/conversation.dart';
import '../server/maps/api.dart';
import 'maps.dart';

/// The map's own conversation, held apart from the book's chat: the same
/// notifier, one instance per map, so talking to a map never moves the chat
/// room's open conversation.
final mapChatProvider = NotifierProvider.autoDispose.family<ConversationNotifier, ConversationState, MapKey>(
  (key) => ConversationNotifier(key.projectId),
);

/// The map's conversation opened: made the first time, then selected in
/// [mapChatProvider]. Answers with its session id.
final mapChatSessionProvider = FutureProvider.autoDispose.family<String, MapKey>((ref, key) async {
  final id = await openMapChat(key.projectId, key.mapId);
  await ref.read(mapChatProvider(key).notifier).selectSession(id);
  return id;
});

/// While the map's conversation answers, the map is read again now and then
/// so a redraw shows as soon as it lands, and once more when the answer ends —
/// which is also how a map that was not drawn yet gets its picture, once its
/// questions are answered. The desk's map chat follows the same way.
class MapRedrawWatch extends Notifier<bool> {
  MapRedrawWatch(this.map);
  final MapKey map;

  static const _every = Duration(seconds: 5);
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    ref.listen(mapChatProvider(map).select((s) => s.busy), (was, busy) {
      _timer?.cancel();
      _timer = busy ? Timer.periodic(_every, (_) => _reread()) : null;
      if (was == true && !busy) _reread();
      state = busy;
    });
    return ref.read(mapChatProvider(map)).busy;
  }

  void _reread() {
    ref.invalidate(mapProvider(map));
    ref.invalidate(mapsProvider(map.projectId));
  }
}

final mapRedrawWatchProvider = NotifierProvider.autoDispose.family<MapRedrawWatch, bool, MapKey>(MapRedrawWatch.new);
