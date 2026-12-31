import 'package:flutter/material.dart';

import '../../chat/emblems.dart';
import '../../core/dates.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import 'chat_list_row.dart';
import 'emblem_tile.dart';
import 'pulse.dart';

/// One saved chat in the list: its drawing, its title, when it last moved, and
/// how the last thing said in it begins — or, while the server is answering
/// in it, that it is. Long-press for rename / delete. [nested] sets it in
/// under the work plan it belongs to.
class SessionRow extends StatelessWidget {
  const SessionRow({
    super.key,
    required this.session,
    required this.active,
    required this.onPressed,
    required this.onLongPress,
    this.nested = false,
    this.passage,
  });

  final ChatSessionSummary session;
  final bool active;
  final VoidCallback onPressed;
  final VoidCallback onLongPress;
  final bool nested;

  /// Found by a search: the passage that holds the words, in place of the
  /// chat's last line and given the room to show them.
  final String? passage;

  @override
  Widget build(BuildContext context) {
    final title = session.title.isEmpty ? 'Untitled chat' : session.title;
    final answering = passage == null && session.status != ConversationStatus.idle;
    final line = passage ?? session.preview;
    return ChatListRow(
      leading: EmblemTile(chatEmblem(session.id, session.workMode).name, size: nested ? 36 : ChatListRow.tile),
      title: title,
      semanticLabel: title,
      active: active,
      inset: nested ? 20 : 0,
      onPressed: onPressed,
      onLongPress: onLongPress,
      trailing: Text(formatListTime(session.updatedAt)),
      line: answering
          ? Pulse(
              active: true,
              child: Text('Answering…', style: DsStyle.ui(ChatListRow.lineStep, color: Ds.accent)),
            )
          : line == null
          ? null
          : Text(
              line,
              maxLines: passage == null ? 1 : 4,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(ChatListRow.lineStep, color: Ds.low),
            ),
    );
  }
}
