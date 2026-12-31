import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ds/tokens.dart';
import '../../../ui/hold_to_drag.dart';

/// How long a finger rests on a row, still, before its menu opens. The row
/// lifts first ([liftDelay]), so moving off in between is a drag.
const Duration menuDelay = Duration(milliseconds: 500);

/// A sliver of rows that answer a hold two ways: hold and move carries the
/// row to a new slot, hold and stay opens its menu ([onHold]). A lift let go
/// where it was before the menu came opens it too; a drag that wandered off
/// and back meant to move and opens nothing.
class HoldList extends StatefulWidget {
  const HoldList({
    super.key,
    required this.itemCount,
    required this.extentOf,
    required this.itemBuilder,
    required this.enabled,
    required this.onHold,
    required this.onMove,
    this.canLift,
  });

  final int itemCount;

  /// A row's fixed height, so no slot is ever measured.
  final double Function(int index) extentOf;

  /// A row, keyed by what it shows.
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// Whether rows lift at all — not while a search shows them out of place.
  final bool enabled;
  final ValueChanged<int> onHold;
  final void Function(int from, int to) onMove;

  /// Which rows lift; every one when null.
  final bool Function(int index)? canLift;

  @override
  State<HoldList> createState() => _HoldListState();
}

class _HoldListState extends State<HoldList> {
  final GlobalKey<SliverReorderableListState> _list = GlobalKey();

  late final HoldTravel _finger = HoldTravel(onRelease: () => _menu?.cancel());
  int? _lifted;
  Timer? _menu;

  void _lift(int index) {
    _lifted = index;
    unawaited(HapticFeedback.selectionClick());
    _menu?.cancel();
    _menu = Timer(menuDelay - liftDelay, () {
      if (!mounted || !_finger.still) return;
      _list.currentState?.cancelReorder();
      unawaited(HapticFeedback.mediumImpact());
      widget.onHold(index);
    });
  }

  void _drop(int index) {
    _menu?.cancel();
    if (index == _lifted && _finger.still) widget.onHold(index);
  }

  @override
  void dispose() {
    _menu?.cancel();
    _finger.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverReorderableList(
    key: _list,
    itemCount: widget.itemCount,
    itemExtentBuilder: (i, _) => i >= widget.itemCount ? null : widget.extentOf(i),
    proxyDecorator: _carried,
    onReorderStart: _lift,
    onReorderEnd: _drop,
    onReorderItem: widget.onMove,
    itemBuilder: (context, i) {
      final row = widget.itemBuilder(context, i);
      if (!(widget.canLift?.call(i) ?? true)) return row;
      return HoldToDrag(
        key: row.key,
        index: i,
        enabled: widget.enabled,
        child: Listener(onPointerDown: _finger.down, child: row),
      );
    },
  );

  /// The carried row: the row it lifted, raised a surface step.
  ///
  /// Front-loaded against Flutter's 250ms proxy animation, which is what
  /// drives this: eased out, the raise has arrived in about 80ms, so the row
  /// looks picked up when the hold ends rather than a quarter second later —
  /// and lets go as promptly on the drop. No shadow and no edge: the house
  /// parts surfaces by a step, and the list draws no lines.
  static Widget _carried(Widget child, int index, Animation<double> animation) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final lift = Curves.easeOutQuart.transform(animation.value);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(Ds.void_, Ds.raise, lift),
          borderRadius: BorderRadius.circular(DsGeom.radius * lift),
        ),
        child: child,
      );
    },
  );
}
