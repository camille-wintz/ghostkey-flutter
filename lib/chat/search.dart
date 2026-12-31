import '../server/dto/chat.dart';

/// A conversation the search found, and the line to read under its name: the
/// passage that holds the words, or its own last line where only the name
/// matched.
typedef FoundChat = ({ChatSessionSummary session, String? line});

/// The conversations named [query] first, then those it was said in, each once
/// and in the order it came. A passage from a conversation the list does not
/// have (deleted a moment ago) is left out.
List<FoundChat> foundChats(List<ChatSessionSummary> sessions, List<ChatSearchHit> hits, String query) {
  final needle = query.trim().toLowerCase();
  final passages = <String, String>{};
  for (final hit in hits) {
    passages.putIfAbsent(hit.sessionId, () => hit.snippet);
  }
  final byId = {for (final s in sessions) s.id: s};
  final named = {
    for (final s in sessions)
      if (s.title.toLowerCase().contains(needle)) s.id,
  };
  return [
    for (final id in {...named, ...passages.keys})
      if (byId[id] case final session?) (session: session, line: passages[id] ?? session.preview),
  ];
}
