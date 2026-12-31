import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../ds/tokens.dart';
import '../../../../ui/press.dart';

/// One step back or on, through the pages or the notes. Dimmed where there is
/// nowhere to go.
class StepArrow extends StatelessWidget {
  const StepArrow({super.key, required this.forward, required this.label, required this.onPressed});
  final bool forward;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      width: DsGeom.row,
      height: DsGeom.row,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? Ds.veil : const Color(0x00000000),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Icon(
        forward ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
        size: 20,
        color: onPressed == null ? Ds.faint : Ds.soft,
      ),
    ),
  );
}
