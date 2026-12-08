import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';

/// One note in the list: a page glyph and its title. The open one sits on a
/// surface step; a series note carries the "Series" word.
class NoteTile extends StatelessWidget {
  const NoteTile({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.onLongPress,
    this.series = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// A library text every book of the series lists after its own notes.
  final bool series;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: active,
    hint: series ? null : 'Hold and drag to move',
    child: Press(
      onPressed: onTap,
      onLongPress: onLongPress,
      semanticLabel: [label, if (series) 'Series'].join(', '),
      builder: (context, pressed) => Container(
        height: noteRowHeight,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.only(left: 18, right: 8),
        decoration: BoxDecoration(
          color: active
              ? Ds.raise
              : pressed
              ? Ds.veil
              : const Color(0x00000000),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.stickyNote, size: 16, color: active ? Ds.accent : Ds.low),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: active ? Ds.hi : Ds.soft),
              ),
            ),
            if (series) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
                child: Text('SERIES', style: DsStyle.eyebrow(color: Ds.low)),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
