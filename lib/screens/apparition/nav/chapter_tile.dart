import 'package:flutter/material.dart';

import '../../../core/plan_markers.dart';
import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// One chapter (or note) in the panel: its title, the plan's dot, and the
/// 2px rule when it is the one open. Every row is `DsGeom.row` tall — the
/// drag is slot arithmetic on it, as is the reveal.
class ChapterTile extends StatelessWidget {
  const ChapterTile({
    super.key,
    required this.label,
    required this.active,
    required this.nested,
    required this.onTap,
    this.marker,
    this.onLongPress,
    this.tag,
  });

  final String label;
  final bool active;
  final bool nested;
  final PlanMarker? marker;
  final VoidCallback onTap;

  /// The row's menu on a hold, while a search has rows out of their places
  /// and nothing lifts. Never while a move is saving: that hold was a lift.
  final VoidCallback? onLongPress;

  /// A small caps word after the label — "Series" on a note every book of the
  /// series shares.
  final String? tag;

  @override
  Widget build(BuildContext context) {
    // The active row's 2px rule is drawn inside its own box, so its label has
    // to give back the 2px or every active row shifts right as it is selected.
    final indent = (nested ? 34.0 : 20.0) - (active ? 2 : 0);
    final dot = marker;
    return Semantics(
      selected: active,
      hint: 'Hold and drag to move',
      child: Press(
        onPressed: onTap,
        onLongPress: onLongPress,
        semanticLabel: [label, ?tag, ?dot?.label].join(', '),
        builder: (context, pressed) => Container(
          height: DsGeom.row,
          padding: EdgeInsets.only(left: indent, right: 20),
          decoration: BoxDecoration(
            // The hairline under every row says "tap me" without a chevron;
            // it sits inside the box, so the row stays `DsGeom.row` tall.
            border: Border(
              left: active ? BorderSide(color: Ds.accent, width: 2) : BorderSide.none,
              bottom: BorderSide(color: Ds.edge),
            ),
            color: active
                ? Ds.accentMix(10)
                : pressed
                ? Ds.veil
                : const Color(0x00000000),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.body, color: active ? Ds.hi : Ds.soft),
                ),
              ),
              if (tag case final tag?) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
                  child: Text(tag.toUpperCase(), style: DsStyle.eyebrow(color: Ds.low)),
                ),
              ],
              if (dot != null) ...[
                const SizedBox(width: 10),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: dot.color, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
