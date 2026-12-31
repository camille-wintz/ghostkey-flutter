import '../../rooms/rooms.dart';
import '../client.dart';

/// Tell the server the author is in a room (POST /api/analytics/room-visit).
/// It keeps one row per account, room and UTC day, so a repeat is a no-op.
Future<void> sendRoomVisit(RoomKey room) =>
    apiFetch('/api/analytics/room-visit', method: 'POST', body: {'room': room.name});
