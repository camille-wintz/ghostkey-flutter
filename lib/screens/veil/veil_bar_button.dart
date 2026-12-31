import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// A glyph on its own tile in Veil's bars: the front page's menu, and the way
/// back from an empty kind.
class VeilBarButton extends StatelessWidget {
  const VeilBarButton({super.key, required this.icon, required this.onPressed, required this.semanticLabel});
  final IconData icon;
  final VoidCallback onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: semanticLabel,
    builder: (context, pressed) => Container(
      width: DsGeom.row,
      height: DsGeom.row,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? Ds.raise : Ds.surf,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Icon(icon, size: 20, color: Ds.hi),
    ),
  );
}
