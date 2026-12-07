import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import 'apparition_tab.dart';
import 'apparition_tab_item.dart';

/// The writing room's bottom bar: Streaks, Chapters, Search. Parted from the
/// page by a surface step, not a hairline, and it runs under the gesture bar.
class ApparitionTabBar extends StatelessWidget {
  const ApparitionTabBar({super.key, required this.current, required this.onSelect});
  final ApparitionTab current;
  final ValueChanged<ApparitionTab> onSelect;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ds.panel,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          for (final tab in ApparitionTab.values)
            Expanded(
              child: ApparitionTabItem(tab: tab, active: tab == current, onTap: () => onSelect(tab)),
            ),
        ],
      ),
    ),
  );
}
