import 'package:flutter/widgets.dart';

import '../../../ui/dock/room_dock.dart';
import 'add_to_book_button.dart';
import 'apparition_tab.dart';

/// The writing room's dock: its four pages, and the plus that adds to the
/// book from any of them.
class ApparitionTabBar extends StatelessWidget {
  const ApparitionTabBar({
    super.key,
    required this.current,
    required this.onSelect,
    required this.adding,
    required this.onAdd,
  });
  final ApparitionTab current;
  final ValueChanged<ApparitionTab> onSelect;

  /// Whether the plus's menu is up.
  final bool adding;

  /// Null while there is no book yet to add to.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => RoomDock(
    tabs: [for (final tab in ApparitionTab.values) (label: tab.label, mark: tab.mark)],
    current: current.index,
    onSelect: (i) => onSelect(ApparitionTab.values[i]),
    trailing: AddToBookButton(open: adding, onPressed: onAdd),
  );
}
