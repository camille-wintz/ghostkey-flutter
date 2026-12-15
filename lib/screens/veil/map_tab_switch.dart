import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

enum MapTab { whoIsWhere, trips, change }

/// The three things beside a map, as a pill over its picture. The selected
/// segment is lit.
class MapTabSwitch extends StatelessWidget {
  const MapTabSwitch({super.key, required this.tab, required this.onTab});
  final MapTab tab;
  final ValueChanged<MapTab> onTab;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: const Color(0xC7090B0E), borderRadius: BorderRadius.circular(DsGeom.radiusRound)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _segment(MapTab.whoIsWhere, "Who's where"),
        const SizedBox(width: 2),
        _segment(MapTab.trips, 'Trips'),
        const SizedBox(width: 2),
        _segment(MapTab.change, 'Change it'),
      ],
    ),
  );

  Widget _segment(MapTab value, String label) {
    final on = value == tab;
    return Semantics(
      selected: on,
      button: true,
      child: Press(
        onPressed: () => onTab(value),
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? Ds.raise : (pressed ? Ds.veilHi : const Color(0x00000000)),
            borderRadius: BorderRadius.circular(DsGeom.radiusRound),
            boxShadow: on ? [BoxShadow(color: Ds.accentMix(35), blurRadius: 14)] : null,
          ),
          child: Text(
            label,
            style: DsStyle.ui(DsText.ui, color: on ? Ds.hi : Ds.mid, weight: on ? FontWeight.w600 : FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
