import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/icons.dart';
import '../../ui/room_back_button.dart';
import '../../ui/text.dart';
import '../../ui/tile_button.dart';

/// The front page's bar: the way back to the book, the room's mark, whose
/// world this is, and the menu for the bible as a whole.
class VeilHomeBar extends StatelessWidget {
  const VeilHomeBar({super.key, required this.book, required this.onBack, this.onMore});
  final String book;
  final VoidCallback onBack;

  /// Null until the bible has answered: there is nothing to act on yet.
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 8, 20, 0),
    child: SizedBox(
      height: DsGeom.row,
      child: Row(
        children: [
          RoomBackButton(onPressed: onBack, semanticLabel: 'Back to the book'),
          RoomIcon(RoomMark.veil, size: 32, color: Ds.accent),
          const SizedBox(width: 10),
          Expanded(child: UiText(book, step: DsText.ui, color: Ds.low, maxLines: 1)),
          if (onMore case final onMore?) ...[
            const SizedBox(width: 10),
            TileButton(icon: LucideIcons.ellipsis, onPressed: onMore, semanticLabel: 'More'),
          ],
        ],
      ),
    ),
  );
}
