import 'dart:math' as math;
import 'dart:ui';

/// Where a map's picture lies on the screen, in the room the panel leaves
/// over it. Pure, so the stage only draws.
///
/// [free] is the height above the panel, [aspect] the picture's height over
/// its width, [top] the system bar's height.
Rect pictureRect({required Size screen, required double free, required double aspect, double top = 0}) {
  // A touch wider than the screen, so the paper has no side edges.
  final width = screen.width + 12;
  final height = width * aspect;
  const lead = 22.0;
  // It may run a little under the panel, where it is fading out anyway.
  if (top + lead + height <= free + 34) {
    final y = math.max(top + lead, top + (free - top - height) / 2);
    return Rect.fromLTWH(-6, y, width, height);
  }
  // A tall panel: the whole map drawn in, rather than half of it hidden.
  final shown = math.max(80.0, free - top - 10);
  return Rect.fromLTWH((screen.width - shown / aspect) / 2, top + 10, shown / aspect, shown);
}

/// The picture closed in on [focus] (fractions of it): [zoom] times its usual
/// width, the point in the middle of the free room unless that would show
/// past the picture's edge.
Rect pictureRectOn({
  required Size screen,
  required double free,
  required double aspect,
  required Offset focus,
  double zoom = 2,
}) {
  final width = (screen.width + 12) * zoom;
  final height = width * aspect;
  double held(double wanted, double size, double room) =>
      size <= room ? (room - size) / 2 : wanted.clamp(room - size, 0.0);
  final left = held(screen.width / 2 - focus.dx * width, width, screen.width);
  final top = held(free * 0.52 - focus.dy * height, height, free);
  return Rect.fromLTWH(left, top, width, height);
}
