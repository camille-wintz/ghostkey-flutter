import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// The chapter numbers around the one picked, and "All" for the full list.
class ChapterNumbers extends StatelessWidget {
  const ChapterNumbers({
    super.key,
    required this.indexes,
    required this.picked,
    required this.onPick,
    required this.onAll,
  });

  /// Zero-based places in the book; drawn one-based.
  final List<int> indexes;
  final int picked;
  final ValueChanged<int> onPick;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final i in indexes)
        _Chip(label: '${i + 1}', semanticLabel: 'Chapter ${i + 1}', on: i == picked, onPressed: () => onPick(i)),
      _Chip(label: 'All', semanticLabel: 'All chapters', on: false, onPressed: onAll, wide: true),
    ],
  );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.semanticLabel, required this.on, required this.onPressed, this.wide = false});
  final String label;
  final String semanticLabel;
  final bool on;
  final VoidCallback onPressed;
  final bool wide;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: semanticLabel,
    builder: (context, pressed) => Semantics(
      selected: on,
      child: AnimatedContainer(
        duration: DsMotion.duration,
        width: wide ? null : DsGeom.row,
        height: DsGeom.row,
        padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 0),
        decoration: BoxDecoration(
          color: on ? Ds.accent : (pressed ? Ds.veilHi : Ds.veil),
          borderRadius: BorderRadius.circular(DsGeom.radius),
          boxShadow: [if (on) BoxShadow(color: Ds.accentMix(42), blurRadius: 14)],
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: DsStyle.ui(wide ? DsText.ui : DsText.body, color: on ? Ds.void_ : Ds.mid, weight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}
