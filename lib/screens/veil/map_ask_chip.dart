import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// A quick start for the map's conversation: a word that drops a sentence
/// into the composer to be finished.
class MapAskChip extends StatelessWidget {
  const MapAskChip({super.key, required this.label, required this.onPressed, this.color});
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Press(
      onPressed: onPressed,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? Ds.raise : Ds.surf,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DsStyle.ui(DsText.ui, color: color ?? Ds.soft, weight: FontWeight.w600),
        ),
      ),
    ),
  );
}
