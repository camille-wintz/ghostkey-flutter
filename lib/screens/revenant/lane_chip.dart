import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';

/// Another timeline an event can also be on, in its track's colour: pressed
/// to put it there, pressed again to take it off.
class LaneChip extends StatelessWidget {
  const LaneChip({super.key, required this.name, required this.index, required this.on, required this.onPressed});
  final String name;

  /// Its place in the stack, which is its colour.
  final int index;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: on,
    child: Press(
      onPressed: onPressed,
      semanticLabel: 'Also on $name',
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: on ? Ds.veilHi : (pressed ? Ds.veil : Ds.cardWash),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Dot(color: on ? Ds.track(index) : Ds.track(index).withValues(alpha: 0.35), glow: on),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: on ? Ds.hi : Ds.low, weight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
