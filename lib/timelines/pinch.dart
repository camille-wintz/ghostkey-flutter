import 'dart:math' as math;
import 'dart:ui' show Offset;

/// Two fingers on the board, read as a zoom. Fed raw pointers, because the
/// scroll view already owns one finger's drag and a gesture recognizer would
/// have to win it from the scroll first.
class Pinch {
  final _at = <int, Offset>{};
  double _span = 0;

  bool get active => _at.length >= 2;

  /// A finger landed. True when it makes a pinch begin.
  bool down(int pointer, Offset at) {
    _at[pointer] = at;
    if (_at.length != 2) return false;
    _span = _measure();
    return true;
  }

  /// A finger moved: the zoom step since the last move and how far down the
  /// fingers centre, or null when this isn't a pinch.
  ({double step, double focalY})? move(int pointer, Offset at) {
    if (!_at.containsKey(pointer)) return null;
    _at[pointer] = at;
    if (!active) return null;
    final span = _measure();
    final step = span / _span;
    _span = span;
    final pair = _pair();
    return (step: step, focalY: (pair.$1.dy + pair.$2.dy) / 2);
  }

  /// A finger lifted. True when it ends the pinch.
  bool up(int pointer) {
    final was = active;
    _at.remove(pointer);
    if (active) _span = _measure();
    return was && !active;
  }

  (Offset, Offset) _pair() {
    final it = _at.values.iterator..moveNext();
    final a = it.current;
    it.moveNext();
    return (a, it.current);
  }

  /// The fingers' distance, never under a thumb's width: two fingers landing
  /// almost together would otherwise make the first move a giant step.
  double _measure() {
    final (a, b) = _pair();
    return math.max(40, (a - b).distance);
  }
}
