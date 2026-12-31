import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/dock/dock_geometry.dart';
import '../../../ui/press.dart';

/// The dock's plus: the primary button around the mark alone, turned to a
/// cross while its menu is up.
class AddToBookButton extends StatelessWidget {
  const AddToBookButton({super.key, required this.open, required this.onPressed});
  final bool open;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: open ? 'Close' : 'Add to the book',
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      width: dockHeight,
      height: dockHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DsGeom.radius),
        color: Color.alphaBlend(Ds.accentMix(pressed ? 20 : 12), dockGround),
        border: Border.all(color: pressed ? Ds.accent : Ds.accentMix(55)),
        boxShadow: [BoxShadow(color: Ds.accentMix(42), blurRadius: 14)],
      ),
      child: AnimatedRotation(
        turns: open ? 1 / 8 : 0,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: Icon(LucideIcons.plus, size: 24, color: Ds.accent),
      ),
    ),
  );
}
