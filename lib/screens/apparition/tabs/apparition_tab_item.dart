import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'apparition_tab.dart';

/// One door in the bottom bar. The current one is lit — its mark gives off
/// the accent rather than sitting in a box — and the others stay quiet.
class ApparitionTabItem extends StatelessWidget {
  const ApparitionTabItem({super.key, required this.tab, required this.active, required this.onTap});
  final ApparitionTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onTap,
    semanticLabel: tab.label,
    builder: (context, pressed) {
      final ink = active ? Ds.accent200 : (pressed ? Ds.soft : Ds.low);
      return Semantics(
        selected: active,
        child: SizedBox(
          height: 58,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: DsMotion.duration,
                width: 52,
                height: 28,
                decoration: BoxDecoration(
                  color: active ? Ds.accentMix(16) : (pressed ? Ds.veil : Ds.accentMix(0)),
                  borderRadius: BorderRadius.circular(DsGeom.radiusRound),
                  boxShadow: [if (active) BoxShadow(color: Ds.accentMix(28), blurRadius: 18, spreadRadius: -2)],
                ),
                child: Icon(tab.icon, size: 18, color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                tab.label,
                style: DsStyle.ui(DsText.eyebrow, color: ink, weight: active ? FontWeight.w700 : FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    },
  );
}
