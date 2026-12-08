import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/room_back_button.dart';
import '../../ui/room_bar_action.dart';

/// The entity page's top row: the way back UP to the roster at the left, the
/// page's mode at the right. The name is not here: it is the page's title,
/// under the portrait in [EntityHero], as on the desk.
///
/// The mode is a real button: Edit while reading, Done while editing — every
/// field saves as it is written, so Done saves nothing. Reading, a second
/// button can sit before it ([besideEdit], the ID card on a character).
/// Editing, the card's own actions (rename, hide) follow it: reading a
/// dossier changes nothing.
class VeilHeader extends StatelessWidget {
  const VeilHeader({
    super.key,
    required this.onBack,
    required this.editing,
    required this.onEdit,
    required this.onDone,
    this.onMore,
    this.besideEdit,
  });

  final VoidCallback onBack;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onDone;

  /// The card's own actions (rename, hide), offered while editing.
  final VoidCallback? onMore;

  /// A second button before Edit — the ID card, on a character being read.
  final Widget? besideEdit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 6, 10, 4),
    child: Row(
      children: [
        RoomBackButton(onPressed: onBack, semanticLabel: 'Back to Veil'),
        const Spacer(),
        if (!editing)
          if (besideEdit case final beside?) ...[beside, const SizedBox(width: 8)],
        GkButton(
          label: editing ? 'Done' : 'Edit',
          onPressed: editing ? onDone : onEdit,
          leading: Icon(editing ? LucideIcons.check : LucideIcons.pencil, size: 15, color: Ds.accent),
        ),
        if (editing)
          if (onMore case final onMore?) ...[
            const SizedBox(width: 2),
            RoomBarAction(icon: LucideIcons.ellipsisVertical, onPressed: onMore, semanticLabel: 'More'),
          ],
      ],
    ),
  );
}
