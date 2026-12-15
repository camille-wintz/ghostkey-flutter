import 'package:flutter/material.dart';

import '../../../ui/room_tab_bar.dart';
import 'apparition_tab.dart';
import 'apparition_tab_item.dart';

/// The writing room's bottom bar: Streaks, Chapters, Search. Drawn on the
/// rooms' shared frosted ground, [RoomTabBarSurface].
class ApparitionTabBar extends StatelessWidget {
  const ApparitionTabBar({super.key, required this.current, required this.onSelect});
  final ApparitionTab current;
  final ValueChanged<ApparitionTab> onSelect;

  @override
  Widget build(BuildContext context) => RoomTabBarSurface(
    child: Row(
      children: [
        for (final tab in ApparitionTab.values)
          Expanded(
            child: ApparitionTabItem(tab: tab, active: tab == current, onTap: () => onSelect(tab)),
          ),
      ],
    ),
  );
}
