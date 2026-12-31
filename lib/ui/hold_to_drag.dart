import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// How long a finger rests on a row before it lifts.
///
/// Short, because the hold is dead time twice over: nothing moves during it,
/// and Flutter's own lift animation only starts once it is up. Well under the
/// platform's 500ms long press and still long enough that a flick down the
/// list is a scroll — the recogniser fails the drag the moment the finger
/// travels, so the risk of going lower is a lift on a slow scroll, not on a
/// fast one.
const Duration liftDelay = Duration(milliseconds: 200);

/// A row that lifts after [liftDelay] — Flutter's own delayed drag start,
/// with the house's hold rather than the platform's 500ms long press.
class HoldToDrag extends ReorderableDragStartListener {
  const HoldToDrag({super.key, required super.child, required super.index, super.enabled});

  @override
  MultiDragGestureRecognizer createRecognizer() =>
      DelayedMultiDragGestureRecognizer(delay: liftDelay, debugOwner: this);
}

/// How far the finger on a row has been from where it went down: what tells a
/// hold, which opens a row's menu, from a drag that came back to its own slot.
///
/// Followed on the pointer router, because the row the finger went down on
/// leaves the tree once it is lifted. Hand [down] to a `Listener` around the
/// row, and [dispose] with the list.
class HoldTravel {
  HoldTravel({this.onRelease});

  /// The finger let go, or was taken away.
  final VoidCallback? onRelease;

  int? _pointer;
  Offset _downAt = Offset.zero;
  double _travel = 0;

  /// The finger never left the spot it went down on. Still answers after the
  /// release, until the next finger goes down.
  bool get still => _travel < kTouchSlop;

  void down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _downAt = event.position;
    _travel = 0;
    GestureBinding.instance.pointerRouter.addRoute(event.pointer, _follow);
  }

  void _follow(PointerEvent event) {
    if (event is PointerMoveEvent) _travel = max(_travel, (event.position - _downAt).distance);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      dispose();
      onRelease?.call();
    }
  }

  void dispose() {
    final pointer = _pointer;
    _pointer = null;
    if (pointer != null) GestureBinding.instance.pointerRouter.removeRoute(pointer, _follow);
  }
}
