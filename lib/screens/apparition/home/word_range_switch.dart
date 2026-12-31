import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../rewards/ledger.dart';
import '../../../ui/press.dart';

/// This week · This month · This year, as one segmented control: a track cut
/// one step into the page, the picked span lit.
class WordRangeSwitch extends StatelessWidget {
  const WordRangeSwitch({super.key, required this.value, required this.onChanged});
  final WordRange value;
  final ValueChanged<WordRange> onChanged;

  static String labelFor(WordRange range) => switch (range) {
    WordRange.week => 'This week',
    WordRange.month => 'This month',
    WordRange.year => 'This year',
  };

  @override
  Widget build(BuildContext context) => Container(
    height: DsGeom.row,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        for (final range in WordRange.values)
          Expanded(
            child: Semantics(
              selected: range == value,
              child: Press(
                onPressed: () => onChanged(range),
                semanticLabel: labelFor(range),
                builder: (context, pressed) => AnimatedContainer(
                  duration: DsMotion.duration,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: range == value ? Ds.accentMix(20) : (pressed ? Ds.veil : Ds.accentMix(0)),
                    borderRadius: BorderRadius.circular(DsGeom.radius - 4),
                    boxShadow: [
                      if (range == value)
                        BoxShadow(color: Ds.accentMix(35), blurRadius: 14, blurStyle: BlurStyle.outer),
                    ],
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      labelFor(range),
                      maxLines: 1,
                      style: DsStyle.ui(
                        DsText.ui,
                        color: range == value ? Ds.hi : Ds.mid,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
