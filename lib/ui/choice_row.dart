import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../ds/tokens.dart';
import 'press.dart';
import 'text.dart';

/// One of a few ways to do a thing, picked before the button that does it:
/// what it is, a line on it, a tick on the one in force.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onPressed,
  });
  final String title;
  final String detail;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: title,
    builder: (context, pressed) => Container(
      constraints: const BoxConstraints(minHeight: 56),
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: pressed ? Ds.veilHi : (selected ? Ds.veil : const Color(0x00000000)),
        border: Border.all(color: selected ? Ds.accentMix(55) : Ds.edge),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                UiText(title, color: selected ? Ds.hi : Ds.soft),
                UiText(detail, step: DsText.ui, color: Ds.low),
              ],
            ),
          ),
          if (selected) Icon(LucideIcons.check, size: 17, color: Ds.accent),
        ],
      ),
    ),
  );
}
