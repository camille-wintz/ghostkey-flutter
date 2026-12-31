import '../core/dates.dart';
import '../server/dto/chat.dart';

// The chats drawer as a list: every conversation, newest first, a heading
// wherever the age changes.

sealed class DrawerEntry {
  const DrawerEntry();
}

class DrawerHeading extends DrawerEntry {
  const DrawerHeading(this.label);
  final String label;
}

class DrawerSession extends DrawerEntry {
  const DrawerSession(this.session);
  final ChatSessionSummary session;
}

/// In the order given (newest first), a heading wherever the age changes.
List<DrawerEntry> drawerEntries(List<ChatSessionSummary> sessions, {DateTime? now}) {
  final at = now ?? DateTime.now();
  final out = <DrawerEntry>[];
  String? last;
  for (final s in sessions) {
    final label = ageLabel(s.updatedAt, now: at);
    if (label != last) out.add(DrawerHeading(label));
    last = label;
    out.add(DrawerSession(s));
  }
  return out;
}
