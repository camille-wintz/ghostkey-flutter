import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../rooms/rooms.dart';
import 'new_novel_sheet.dart';
import 'shelf_door.dart';

/// What the shelf shows when there is no shelf (the desk's `EmptyShelfCard`):
/// the three ways to start a book, standing on the shelf itself, because one
/// card with the choices a tap behind it hid that a world bible is a way in at
/// all. Each opens the New novel sheet at its own step; the sheet's first
/// question is these same doors.
class EmptyShelfCard extends StatelessWidget {
  const EmptyShelfCard({super.key, required this.onPick});
  final ValueChanged<NewNovelStep> onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ShelfDoor(
        lit: true,
        room: RoomKey.apparition,
        icon: LucideIcons.plus,
        title: 'Start from scratch',
        text: 'Name it and begin on a blank page.',
        onPressed: () => onPick(NewNovelStep.scratch),
      ),
      const SizedBox(height: 12),
      ShelfDoor(
        room: RoomKey.wisp,
        icon: LucideIcons.fileUp,
        title: 'Import my manuscript',
        text: 'Word, EPUB, PDF or text.',
        onPressed: () => onPick(NewNovelStep.manuscript),
      ),
      const SizedBox(height: 12),
      ShelfDoor(
        room: RoomKey.veil,
        icon: LucideIcons.bookOpen,
        title: 'Import my world bible',
        text: 'Your characters, places and lore.',
        onPressed: () => onPick(NewNovelStep.bible),
      ),
    ],
  );
}
