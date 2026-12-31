import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../press.dart';
import 'dock_glyph.dart';
import 'room_dock.dart';

/// One door in the dock. The lit ground under the current one is the dock's,
/// which slides between them; the item only inks its mark and its name.
class DockItem extends StatelessWidget {
  const DockItem({super.key, required this.tab, required this.active, required this.onTap});
  final DockTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: active,
      child: Press(
        onPressed: onTap,
        builder: (context, pressed) {
          final quiet = pressed ? Ds.soft : Ds.mid;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DockGlyph(mark: tab.mark, active: active, color: active ? Ds.accent : quiet),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                softWrap: false,
                style: DsStyle.ui(const DsStep(12, 16), color: active ? Ds.hi : quiet, weight: FontWeight.w600),
              ),
            ],
          );
        },
      ),
    ),
  );
}
