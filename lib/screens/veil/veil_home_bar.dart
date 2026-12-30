import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/icons.dart';
import '../../ui/press.dart';
import '../../ui/room_back_button.dart';
import '../../ui/text.dart';

/// The front page's bar: the way back to the book, the room's mark, whose
/// world this is, and the plus. The room's name is the page's title, so the
/// bar has no line under it and no title of its own.
class VeilHomeBar extends StatelessWidget {
  const VeilHomeBar({super.key, required this.book, required this.onBack, this.onAdd});
  final String book;
  final VoidCallback onBack;

  /// Null until the bible has answered: there is nothing to add to yet.
  final VoidCallback? onAdd;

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
          if (onAdd case final onAdd?) ...[
            const SizedBox(width: 10),
            Press(
              onPressed: onAdd,
              semanticLabel: 'Add to your world',
              builder: (context, pressed) => Container(
                width: DsGeom.row,
                height: DsGeom.row,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pressed ? Ds.raise : Ds.surf,
                  borderRadius: BorderRadius.circular(DsGeom.radius),
                ),
                child: Icon(LucideIcons.plus, size: 20, color: Ds.hi),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
