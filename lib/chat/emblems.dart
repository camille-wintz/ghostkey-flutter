import '../server/dto/chat.dart';

// The small drawing a conversation wears in the list. What it is for picks the
// drawings it can have; which of them is its id's, so it keeps the same one
// for good. A copy of ghost-key src/mobile/rooms/phantom/chatEmblem.ts: change
// the two together, or a chat changes its picture between the phone's two
// clients.

/// A file of `assets/phantom/emblems/`.
enum ChatEmblem { hourglass, key, potion, towers, portrait, feather, letter, raven }

List<ChatEmblem> _emblemsFor(ChatWorkMode? mode) => switch (mode) {
  ChatWorkMode.plot => const [ChatEmblem.hourglass, ChatEmblem.key],
  ChatWorkMode.world => const [ChatEmblem.potion, ChatEmblem.towers, ChatEmblem.portrait],
  // One set for the two: the chat itself moves a conversation between them.
  ChatWorkMode.manuscript || ChatWorkMode.chapters => const [ChatEmblem.feather, ChatEmblem.letter],
  ChatWorkMode.research => const [ChatEmblem.raven, ChatEmblem.key],
  ChatWorkMode.series => const [ChatEmblem.towers, ChatEmblem.hourglass],
  null => ChatEmblem.values,
};

ChatEmblem chatEmblem(String id, ChatWorkMode? mode) {
  final set = _emblemsFor(mode);
  final sum = id.codeUnits.fold(0, (total, unit) => total + unit);
  return set[sum % set.length];
}
