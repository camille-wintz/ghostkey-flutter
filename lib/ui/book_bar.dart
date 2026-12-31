import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../ds/tokens.dart';
import '../rooms/icons.dart';
import 'text.dart';
import 'tile_button.dart';

/// The bar over a page that opens on a title of its own: the way back, whose
/// book this is, and the room's mark.
class BookBar extends StatelessWidget {
  const BookBar({
    super.key,
    required this.book,
    required this.mark,
    required this.onBack,
    this.backLabel = 'Back to the book',
  });
  final String book;
  final RoomMark mark;
  final VoidCallback onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
    child: Row(
      spacing: 10,
      children: [
        TileButton(icon: LucideIcons.chevronLeft, onPressed: onBack, semanticLabel: backLabel),
        Expanded(child: UiText(book, step: DsText.ui, color: Ds.low, maxLines: 1)),
        RoomIcon(mark, size: 28, color: Ds.accent),
      ],
    ),
  );
}
