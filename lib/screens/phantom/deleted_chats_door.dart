import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import 'chat_list_row.dart';
import 'emblem_tile.dart';

/// The way to the deleted chats, at the list's end and always there: the last
/// chat deleted leaves no row to hang it on. A card of its own, as wide as the
/// button under the list, so it does not read as one more chat.
class DeletedChatsDoor extends StatelessWidget {
  const DeletedChatsDoor({super.key, required this.count, required this.onPressed});

  /// How many wait there; null until it is known.
  final int? count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: ChatListRow.margin),
    child: Press(
      onPressed: onPressed,
      semanticLabel: 'Archive',
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: pressed ? Ds.cardWashHi : Ds.cardWash,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            const EmblemTile('trunk', size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Archive',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(ChatListRow.titleStep, color: Ds.soft),
              ),
            ),
            if (count case final count? when count > 0) ...[
              const SizedBox(width: 12),
              Text('$count', style: DsStyle.ui(DsText.ui, color: Ds.mid)),
            ],
            const SizedBox(width: 12),
            Icon(LucideIcons.chevronRight, size: 20, color: Ds.mid),
          ],
        ),
      ),
    ),
  );
}
