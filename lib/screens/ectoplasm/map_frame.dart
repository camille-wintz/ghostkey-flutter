import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/room_back_button.dart';

/// A page that is a map: the map as the whole screen, the way back floating
/// in its corner with the page's name, and one panel over the foot of it. The
/// panel takes the height it needs and the map is given the room left above.
class MapFrame extends StatelessWidget {
  const MapFrame({
    super.key,
    required this.stage,
    required this.panel,
    required this.onBack,
    required this.backLabel,
    this.title,
  });

  /// Given the screen's height at most, and the room over the panel at least.
  final Widget stage;
  final Widget panel;
  final VoidCallback onBack;
  final String backLabel;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Ds.void_,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomMultiChildLayout(
              delegate: _FrameLayout(top: edges.top, bottom: math.max(12, edges.bottom + 4)),
              children: [
                LayoutId(id: _Part.stage, child: stage),
                LayoutId(id: _Part.panel, child: panel),
              ],
            ),
          ),
          Positioned(
            left: 6,
            right: 16,
            top: edges.top + 4,
            child: MapHeader(title: title, onBack: onBack, backLabel: backLabel),
          ),
        ],
      ),
    );
  }
}

/// The way back and what is on the screen, on the map itself.
class MapHeader extends StatelessWidget {
  const MapHeader({super.key, required this.title, required this.onBack, required this.backLabel});
  final String? title;
  final VoidCallback onBack;
  final String backLabel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RoomBackButton(onPressed: onBack, semanticLabel: backLabel),
      if (title case final title?)
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.prose(const DsStep(19, 26), weight: FontWeight.w500).copyWith(
                shadows: [
                  for (final blur in const [4.0, 8.0]) Shadow(color: Ds.void_, blurRadius: blur),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

enum _Part { stage, panel }

class _FrameLayout extends MultiChildLayoutDelegate {
  _FrameLayout({required this.top, required this.bottom});
  final double top;
  final double bottom;

  /// Some of the map always shows.
  static const _leastMap = 130.0;
  static const _side = 10.0;

  @override
  void performLayout(Size size) {
    final panel = layoutChild(
      _Part.panel,
      BoxConstraints.tightFor(width: size.width - 2 * _side)
          .copyWith(maxHeight: math.max(160, size.height - top - bottom - _leastMap)),
    );
    final free = math.max(0.0, size.height - bottom - panel.height);
    layoutChild(
      _Part.stage,
      BoxConstraints(minWidth: size.width, maxWidth: size.width, minHeight: free, maxHeight: size.height),
    );
    positionChild(_Part.stage, Offset.zero);
    positionChild(_Part.panel, Offset(_side, free));
  }

  @override
  bool shouldRelayout(_FrameLayout old) => old.top != top || old.bottom != bottom;
}
