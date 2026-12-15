import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import 'press.dart';

/// One door in a room's bottom bar.
typedef RoomTab = ({String label, IconData icon});

/// A room's bottom bar: its pages as doors, the current one lit — its mark
/// gives off the accent rather than sitting in a box. A frosted panel with an
/// edge on top, and it runs under the gesture bar. Apparition's own bar
/// draws the same, through [RoomTabBarSurface].
class RoomTabBar extends StatelessWidget {
  const RoomTabBar({super.key, required this.tabs, required this.current, required this.onSelect});
  final List<RoomTab> tabs;
  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => RoomTabBarSurface(
    child: Row(
      children: [
        for (var i = 0; i < tabs.length; i++)
          Expanded(
            child: _TabItem(tab: tabs[i], active: i == current, onTap: () => onSelect(i)),
          ),
      ],
    ),
  );
}

/// The ground under a room's bottom bar: the panel let slightly through and
/// frosted, an edge along the top, padded over the gesture bar.
class RoomTabBarSurface extends StatelessWidget {
  const RoomTabBarSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Ds.panel.withValues(alpha: 0.85),
          border: Border(top: BorderSide(color: Ds.edge)),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: child,
        ),
      ),
    ),
  );
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.active, required this.onTap});
  final RoomTab tab;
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.eyebrow, color: ink, weight: active ? FontWeight.w700 : FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    },
  );
}
