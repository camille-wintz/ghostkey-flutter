import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// Minor · Notable · Major: how much an event weighs in the story, which is
/// how large it draws and whether its name keeps its room.
class WeightSwitch extends StatelessWidget {
  const WeightSwitch({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  static const _labels = ['Minor', 'Notable', 'Major'];

  @override
  Widget build(BuildContext context) => Container(
    height: DsGeom.row,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        for (final (i, label) in _labels.indexed)
          Expanded(
            child: Semantics(
              selected: value == i + 1,
              child: Press(
                onPressed: () => value == i + 1 ? null : onChanged(i + 1),
                semanticLabel: label,
                builder: (context, pressed) => AnimatedContainer(
                  duration: DsMotion.duration,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == i + 1 ? Ds.accentMix(14) : (pressed ? Ds.veil : const Color(0x00000000)),
                    borderRadius: BorderRadius.circular(DsGeom.radius - 3),
                    boxShadow: [
                      if (value == i + 1)
                        BoxShadow(color: Ds.accentMix(30), blurRadius: 14, blurStyle: BlurStyle.outer),
                    ],
                  ),
                  child: Text(
                    label,
                    style: DsStyle.ui(
                      DsText.ui,
                      color: value == i + 1 ? Ds.accent200 : Ds.mid,
                      weight: FontWeight.w600,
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
