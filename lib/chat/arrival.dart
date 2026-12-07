/// Where the chat room opens when a door elsewhere sends the author into it:
/// a conversation, and the first thing said in it. The desk's generic
/// `?session=…&ask=…` — the chat does not know who asked.
class ChatArrival {
  const ChatArrival({required this.sessionId, this.ask, this.draft, this.attach});
  final String sessionId;

  /// Sent as the author's message once the conversation is open.
  final String? ask;

  /// Typed into the composer, unsent, for the author to finish — a quote to
  /// ask a question about.
  final String? draft;

  /// A library item to send with [ask] — a failed import's file, handed to
  /// the chat to bring in by hand.
  final ({String itemId, String title})? attach;
}
