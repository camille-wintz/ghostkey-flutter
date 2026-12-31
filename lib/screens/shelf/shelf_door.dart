import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../ui/surface.dart';

/// One way to start a book, drawn the way a room's row is: a plate, a name, a
/// line and an arrow. [room] is whose plate it wears.
class ShelfDoor extends StatelessWidget {
  const ShelfDoor({
    super.key,
    this.lit = false,
    required this.room,
    required this.icon,
    required this.title,
    required this.text,
    required this.onPressed,
  });

  /// The one door to notice first.
  final bool lit;
  final RoomKey room;
  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onPressed;

  static const _padding = EdgeInsets.fromLTRB(10, 10, 14, 10);

  @override
  Widget build(BuildContext context) => lit
      ? LitSurface(onPressed: onPressed, semanticLabel: title, padding: _padding, child: _row())
      : Surface(onPressed: onPressed, semanticLabel: title, padding: _padding, child: _row());

  Widget _row() {
    final tile = roomFor(room).tile;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17 / 60 * 52),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: const Alignment(0.1, 1),
                colors: [tile.start, tile.end],
              ),
            ),
            child: Icon(icon, size: 25, color: const Color(0xFFFFFFFF)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(const DsStep(17, 23), color: Ds.hi, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.body, color: Ds.mid),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(LucideIcons.arrowRight, size: 16, color: Ds.mid),
        ],
      ),
    );
  }
}
