import 'board_camera.dart';
import 'board_layout.dart';

/// The upright board as a scroll: at a zoom of [mpp] minutes a pixel, the
/// board is the story's length in pixels with room above and below it, and
/// a scroll offset is how far down it the screen's top sits. The platform's
/// scroll view owns the offset — drag, fling, the edges — and this says what
/// moment it is; a pinch changes the zoom and says where the offset goes so
/// the moment under the fingers holds still.
class BoardView {
  /// Fitted to the whole story, or kept at `camera` (a new screen height).
  factory BoardView({required BoardExtent extent, required double height, BoardCamera? camera}) {
    final start = (camera ?? BoardCamera.fit(extent, height)).clamp(extent, height);
    final view = BoardView._(extent, height, start.mpp);
    view.initialOffset = view.offsetOf(start).clamp(0.0, view.maxOffset);
    return view;
  }

  BoardView._(this.extent, this.height, this._mpp);

  final BoardExtent extent;
  final double height;
  double _mpp;

  /// Where the scroll starts.
  late final double initialOffset;

  double get mpp => _mpp;

  /// The earliest the screen's top may show at a zoom: as [BoardCamera.clamp]
  /// keeps it, so the scroll's ends are the camera's.
  double _first(double mpp) => extent.min - height * 0.6 * mpp;
  double _last(double mpp) => extent.max - height * 0.4 * mpp;

  /// How far the board scrolls.
  double get maxOffset => (_last(_mpp) - _first(_mpp)) / _mpp;

  /// The board's whole height in pixels.
  double get contentHeight => maxOffset + height;

  BoardCamera cameraAt(double offset) => BoardCamera(top: _first(_mpp) + offset * _mpp, mpp: _mpp);

  /// Where `camera`'s top sits down the board, at its own zoom.
  double offsetOf(BoardCamera camera) => (camera.top - _first(camera.mpp)) / camera.mpp;

  /// Zoom by `step` around `focalY` pixels down the screen, from `offset`.
  /// Returns the offset that keeps the moment under the fingers still.
  double zoom(double offset, double focalY, double step) =>
      _go(cameraAt(offset).zoomAt(focalY, step).clamp(extent, height));

  /// Fly into a block until its points come apart; null when no zoom can.
  double? open(GroupDraw group) {
    final next = BoardCamera(top: 0, mpp: _mpp).drillInto(group.times, height, groupGap);
    return next == null ? null : _go(next.clamp(extent, height));
  }

  double _go(BoardCamera camera) {
    _mpp = camera.mpp;
    return offsetOf(camera).clamp(0.0, maxOffset);
  }
}
