import 'dart:math' as math;

import '../core/story_time.dart';

/// The closest the board zooms: this many minutes down the whole board.
const double _closestSpan = 30;

/// The earliest and latest moment anything on the board is drawn at.
typedef BoardExtent = ({int min, int max});

/// Where the upright board looks: time runs down the screen, `top` minutes
/// at the board's first pixel and `mpp` minutes to every pixel below it.
/// Immutable; a gesture makes a new one.
class BoardCamera {
  const BoardCamera({required this.top, required this.mpp});
  final double top;
  final double mpp;

  double y(num at) => (at - top) / mpp;
  double atY(double y) => top + y * mpp;

  /// The whole extent in `height` pixels, with a little room above and below.
  factory BoardCamera.fit(BoardExtent extent, double height) {
    final span = math.max<double>((extent.max - extent.min).toDouble(), minutesPerDay * 2.0);
    final mpp = span * 1.16 / height;
    return BoardCamera(top: extent.min - span * 0.08, mpp: mpp);
  }

  /// Pinch: `scale` above 1 brings time closer, holding still the moment
  /// under `focalY`.
  BoardCamera zoomAt(double focalY, double scale) {
    final at = atY(focalY);
    final mpp = this.mpp / scale;
    return BoardCamera(top: at - focalY * mpp, mpp: mpp);
  }

  BoardCamera panBy(double dy) => BoardCamera(top: top - dy * mpp, mpp: mpp);

  /// Kept from zooming past a minute's detail or out past twice the whole
  /// story, and from leaving the story off the board.
  BoardCamera clamp(BoardExtent extent, double height) {
    final span = math.max<double>((extent.max - extent.min).toDouble(), minutesPerDay * 2.0);
    final mpp = this.mpp.clamp(_closestSpan / height, span * 2 / height);
    final view = height * mpp;
    final top = this.top.clamp(extent.min - view * 0.6, extent.max - view * 0.4);
    return BoardCamera(top: top, mpp: mpp);
  }

  /// Where to go to pull a run of close points apart: around its widest
  /// gap, close enough that the gap opens past [gap] pixels. Null when no
  /// zoom can (they share a moment).
  BoardCamera? drillInto(List<int> times, double height, double gap) {
    var widest = 0;
    var mid = times.first.toDouble();
    for (var i = 1; i < times.length; i++) {
      final d = times[i] - times[i - 1];
      if (d > widest) {
        widest = d;
        mid = (times[i] + times[i - 1]) / 2;
      }
    }
    if (height <= 0 || widest * height / _closestSpan < gap) return null;
    final extent = times.last - times.first;
    final opens = widest * height / (gap * 1.6);
    final span = math.max(_closestSpan, math.min(opens, extent * 1.25));
    final centre = span >= extent ? (times.first + times.last) / 2 : mid;
    final mpp = span / height;
    return BoardCamera(top: centre - span / 2, mpp: mpp);
  }
}
