import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import 'dock_geometry.dart';
import 'dock_item.dart';
import 'dock_mark.dart';

/// One page of a room, as the dock shows it.
typedef DockTab = ({String label, DockMark mark});

/// A room's pages on one floating bar, the lit ground sliding to the current
/// one, and beside it whatever the room keeps in reach ([trailing]). The page
/// runs under it: a list ends in the bottom padding it reads, and a [DockFade]
/// takes it out.
class RoomDock extends StatelessWidget {
  const RoomDock({super.key, required this.tabs, required this.current, required this.onSelect, this.trailing});
  final List<DockTab> tabs;
  final int current;
  final ValueChanged<int> onSelect;

  /// As tall as the dock.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(dockMargin, 0, dockMargin, dockFloat(context)),
    child: SizedBox(
      height: dockHeight,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(dockPad),
              decoration: BoxDecoration(color: dockGround, borderRadius: BorderRadius.circular(DsGeom.radius)),
              // A fixed height: names grow with the system's text size only
              // as far as four of them fit.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.15,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedAlign(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      curve: dockEase,
                      alignment: Alignment(-1 + 2 * current / (tabs.length - 1), 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / tabs.length,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color.alphaBlend(Ds.accentMix(20), dockGround),
                            borderRadius: BorderRadius.circular(dockInnerRadius),
                            boxShadow: [BoxShadow(color: Ds.accentMix(42), blurRadius: 14)],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          Expanded(
                            child: DockItem(tab: tabs[i], active: i == current, onTap: () => onSelect(i)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}
