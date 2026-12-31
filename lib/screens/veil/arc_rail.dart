import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/arcs.dart';

/// An arc's whole length, a section to a row: its name, then a dot for each of
/// its beats. The beat being read is lit, the ones behind it brighter than the
/// ones ahead. A row is the way to its section; single beats are too small for
/// a thumb and are stepped through instead. The desk's `BibleArcRail` in one
/// column.
class ArcRail extends StatelessWidget {
  const ArcRail({super.key, required this.parts, required this.current, required this.onPick});
  final List<ArcPart> parts;

  /// The number of the beat being read.
  final int current;
  final ValueChanged<int> onPick;

  Widget _dots(ArcPart part, {WrapAlignment alignment = WrapAlignment.end}) => Wrap(
    alignment: alignment,
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      for (final step in part.steps)
        SizedBox(
          width: 10,
          height: 10,
          child: Center(
            child: step.n == current
                ? const Dot(size: 10)
                : Dot(size: 8, glow: false, color: step.n < current ? Ds.mid : Ds.faint),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (parts.every((p) => p.name.isEmpty)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final part in parts) _dots(part, alignment: WrapAlignment.start)],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final part in parts)
          if (part.steps.any((s) => s.n == current) case final here)
            Semantics(
              selected: here,
              child: Press(
                onPressed: () => onPick(part.steps.first.n),
                semanticLabel: part.name.isEmpty ? 'The start' : part.name,
                builder: (context, pressed) => Container(
                  constraints: const BoxConstraints(minHeight: DsGeom.row),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ExcludeSemantics(
                          child: UiText(
                            part.name,
                            step: DsText.ui,
                            color: here || pressed ? Ds.hi : Ds.low,
                            maxLines: 2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: _dots(part)),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
