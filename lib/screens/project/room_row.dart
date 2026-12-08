import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../rooms/room_tile.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/billing.dart';
import '../../ui/surface.dart';

/// One room on the project home: its mark, what it is for, and its name.
/// Drawn as a card with an arrow, as the desktop's AppCard is: bare words
/// beside a mark read as a legend, not a door, and authors didn't know to tap.
/// The lock takes the arrow's place. Fires for locked rows too; the screen
/// decides what a locked tap shows.
///
/// What the room does leads and its name follows, as on the desktop: an
/// author looking for "worldbuild" shouldn't have to know it is called Veil.
class RoomRow extends StatelessWidget {
  const RoomRow({
    super.key,
    required this.room,
    required this.granted,
    required this.onOpen,
    this.requiredPlan,
    this.primary = false,
  });
  final Room room;
  final bool granted;
  final Plan? requiredPlan;
  final VoidCallback onOpen;

  /// The room the house is for — Apparition, where the book is: a larger
  /// card over the rest, washed and edged in the accent (the desktop's
  /// `prominence="primary"`).
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final lockedLabel = requiredPlan != null
        ? '${room.title}, locked, needs ${planName(requiredPlan!)}'
        : '${room.title}, locked';
    final row = Row(
      children: [
        RoomTile(tile: room.tile, mark: room.mark, size: primary ? 64 : 52, iconSize: primary ? 31 : 25),
        SizedBox(width: primary ? 16 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                room.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: primary
                    ? DsStyle.prose(const DsStep(22, 27), weight: FontWeight.w600)
                    : DsStyle.ui(const DsStep(17, 23), color: Ds.hi, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                room.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: Ds.mid),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        granted
            ? Icon(LucideIcons.arrowRight, size: primary ? 20 : 16, color: primary ? Ds.accent : Ds.low)
            : Icon(LucideIcons.lock, size: 15, color: Ds.faint),
      ],
    );
    final label = granted ? 'Open ${room.title}' : lockedLabel;
    final padding = primary ? const EdgeInsets.fromLTRB(14, 14, 18, 14) : const EdgeInsets.fromLTRB(10, 10, 14, 10);
    // minHeight 92 / 64 less the vertical padding
    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: primary ? 64 : 44),
      child: row,
    );
    return Opacity(
      opacity: granted ? 1 : 0.55,
      child: primary
          ? LitSurface(onPressed: onOpen, semanticLabel: label, padding: padding, child: body)
          : Surface(onPressed: onOpen, semanticLabel: label, padding: padding, child: body),
    );
  }
}
