import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../ui/surface.dart';

/// One way on, as a card the width of its row: a title, an italic line under
/// it, and what it already holds. The one the screen leans towards is lit
/// ([primary]); the rest sit on the plain card step. [icon] puts the Veil tile
/// beside the title (the face-down card's doors); [compact] is the half-row
/// size two doors share. The desk's `BibleInterviewDoor` and the face-down
/// card's `AppCard` doors.
class VeilDoor extends StatelessWidget {
  const VeilDoor({
    super.key,
    required this.title,
    required this.text,
    required this.onPressed,
    this.note,
    this.icon,
    this.primary = false,
    this.compact = false,
    this.disabled = false,
    this.footer,
  });

  final String title;
  final String text;
  final VoidCallback onPressed;

  /// What the door already holds ("3 answers so far"), small under the line.
  final String? note;
  final IconData? icon;
  final bool primary;
  final bool compact;
  final bool disabled;

  /// Drawn in the note's place when a sentence is not the right shape (a
  /// progress bar).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact && icon != null) ...[Icon(icon, size: 20, color: Ds.accent300), const SizedBox(height: 8)],
        Row(
          children: [
            if (!compact && icon != null) ...[_Tile(icon: icon!), const SizedBox(width: 12)],
            Expanded(
              child: Text(
                title,
                style: DsStyle.prose(compact ? const DsStep(19, 25) : DsText.title, weight: FontWeight.w500),
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 4 : 8),
        Text(
          text,
          style: DsStyle.prose(
            compact ? const DsStep(15, 21) : const DsStep(17, 24),
            color: Ds.mid,
          ).copyWith(fontStyle: FontStyle.italic),
        ),
        if (footer != null) ...[const SizedBox(height: 10), footer!],
        if (note != null || (primary && !compact)) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(note ?? '', style: DsStyle.ui(DsText.ui, color: Ds.low)),
              ),
              if (primary) Icon(LucideIcons.arrowRight, size: 16, color: Ds.accent300),
            ],
          ),
        ],
      ],
    );
    final padding = EdgeInsets.all(compact ? 16 : 20);
    final door = primary
        ? LitSurface(padding: padding, onPressed: disabled ? null : onPressed, semanticLabel: title, child: body)
        : Surface(padding: padding, onPressed: disabled ? null : onPressed, semanticLabel: title, child: body);
    return Opacity(opacity: disabled ? 0.6 : 1, child: door);
  }
}

/// The Veil room's tile, small, beside a lead door's title.
class _Tile extends StatelessWidget {
  const _Tile({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tile = roomFor(RoomKey.veil).tile;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        // The room tile's own cut and light (RoomTile), with the door's mark.
        borderRadius: BorderRadius.circular(17 / 60 * 40),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(0.1, 1),
          colors: [tile.start, tile.end],
        ),
      ),
      child: Icon(icon, size: 20, color: const Color(0xFFFFFFFF)),
    );
  }
}
