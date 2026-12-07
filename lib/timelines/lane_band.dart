import 'board_camera.dart';

/// Screens of board laid out above and below the view.
const double _reach = 2;

/// How close, in screens, the view may come to the band's edge before the
/// lanes are laid out again around it.
const double _margin = 0.5;

/// The stretch of board the lanes are laid out over: the view and [_reach]
/// screens either side of it, at the view's zoom. A drag through time only
/// slides what is already laid out; the lanes are laid out again when the
/// zoom changes or the view nears the band's edge — once every screen and a
/// half of travel instead of every frame.
class LaneBand {
  const LaneBand._(this.camera, this.height);

  /// The band centred on `view`, `viewHeight` pixels tall.
  factory LaneBand.around(BoardCamera view, double viewHeight) => LaneBand._reaching(view, viewHeight, _reach);

  /// The view alone, for while a pinch changes the zoom every frame: a
  /// wider band would be laid out again just as often, at five times the
  /// cost. The first drag after lays out the whole band.
  factory LaneBand.only(BoardCamera view, double viewHeight) => LaneBand._reaching(view, viewHeight, 0);

  factory LaneBand._reaching(BoardCamera view, double viewHeight, double reach) => LaneBand._(
    BoardCamera(top: view.top - viewHeight * reach * view.mpp, mpp: view.mpp),
    viewHeight * (1 + 2 * reach),
  );

  /// Where the band's first pixel sits: the camera the lanes are laid out for.
  final BoardCamera camera;

  /// The band's height in pixels.
  final double height;

  /// How far down the band the view's first pixel sits.
  double shift(BoardCamera view) => (view.top - camera.top) / camera.mpp;

  /// Whether `view` can be drawn by sliding this band, without laying out again.
  bool holds(BoardCamera view, double viewHeight) {
    if (view.mpp != camera.mpp || height != viewHeight * (1 + 2 * _reach)) return false;
    final at = shift(view);
    return at >= viewHeight * _margin && at + viewHeight <= height - viewHeight * _margin;
  }
}
