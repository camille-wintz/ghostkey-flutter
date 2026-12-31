import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/dates.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../ui/press.dart';

/// One deleted chat: its name, how much was said in it and when it went. The
/// whole row brings it back.
class DeletedChatRow extends StatelessWidget {
  const DeletedChatRow({
    super.key,
    required this.chat,
    required this.restoring,
    required this.enabled,
    required this.onRestore,
  });

  final DeletedChatSession chat;

  /// This is the one coming back.
  final bool restoring;
  final bool enabled;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final title = chat.title.isEmpty ? 'Untitled chat' : chat.title;
    final messages = '${chat.messageCount} ${chat.messageCount == 1 ? 'message' : 'messages'}';
    return Press(
      onPressed: onRestore,
      enabled: enabled,
      semanticLabel: 'Restore “$title”',
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
        color: pressed ? Ds.veil : const Color(0x00000000),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(DsText.ui, color: Ds.soft),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$messages · ${formatRelativeTime(chat.deletedAt)}',
                    style: DsStyle.ui(DsText.eyebrow, color: Ds.faint),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 18,
              height: 18,
              child: restoring
                  ? CircularProgressIndicator(strokeWidth: 2, color: Ds.accent)
                  : Icon(LucideIcons.rotateCcw, size: 17, color: Ds.accent),
            ),
          ],
        ),
      ),
    );
  }
}
