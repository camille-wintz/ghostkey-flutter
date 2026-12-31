import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import 'press.dart';

/// A quiet way on, as words alone: what a page also offers, under what it
/// offers first. Dimmed when it waits.
class TextLink extends StatelessWidget {
  const TextLink(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    enabled: onPressed != null,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      height: DsGeom.row,
      alignment: Alignment.center,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : (pressed ? 0.7 : 1),
        child: Text(
          label,
          style: DsStyle.ui(DsText.ui, color: Ds.soft, weight: FontWeight.w600),
        ),
      ),
    ),
  );
}
