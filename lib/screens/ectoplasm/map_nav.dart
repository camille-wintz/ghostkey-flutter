import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

enum MapTab { whoIsWhere, trips, change }

/// The three views of a map, along the foot of its panel.
class MapNav extends StatelessWidget {
  const MapNav({super.key, required this.tab, required this.onTab});
  final MapTab tab;
  final ValueChanged<MapTab> onTab;

  static const _labels = {MapTab.whoIsWhere: "Who's where", MapTab.trips: 'Trips', MapTab.change: 'Change it'};

  @override
  Widget build(BuildContext context) =>
      Row(spacing: 4, children: [for (final t in MapTab.values) Expanded(child: _segment(t))]);

  Widget _segment(MapTab value) {
    final on = value == tab;
    return Semantics(
      selected: on,
      child: Press(
        onPressed: () => onTab(value),
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          height: DsGeom.row,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? Ds.accentMix(14) : (pressed ? Ds.veil : const Color(0x00000000)),
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Text(
            _labels[value]!,
            maxLines: 1,
            style: DsStyle.ui(const DsStep(14, 20), color: on ? Ds.accent : Ds.mid, weight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
