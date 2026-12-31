import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/icons.dart';
import '../../ui/text.dart';
import 'veil_bar_button.dart';

/// The bar over an empty kind: the way back to Veil, whose world this is, and
/// the room's mark. The kind's name is the page's title, and adding is the
/// page's own button.
class VeilKindEmptyBar extends StatelessWidget {
  const VeilKindEmptyBar({super.key, required this.book, required this.onBack});
  final String book;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
    child: Row(
      spacing: 10,
      children: [
        VeilBarButton(icon: LucideIcons.chevronLeft, onPressed: onBack, semanticLabel: 'Back to Veil'),
        Expanded(child: UiText(book, step: DsText.ui, color: Ds.low, maxLines: 1)),
        RoomIcon(RoomMark.veil, size: 28, color: Ds.accent),
      ],
    ),
  );
}
