import 'dart:math' as math;

import '../../timelines/board_layout.dart';

/// Where things sit across one lane's column, in pixels.
abstract final class LaneGeometry {
  /// Where the lane's line runs.
  static const double lineX = 28;

  /// Where a tag starts, past its stem.
  static const double tagX = 46;

  /// The box a mark is drawn in, centred on its moment: tall enough for a
  /// three-line tag.
  static const double markBox = 160;

  /// The ruler's width, pinned at the left.
  static const double ruler = 60;

  /// A tag's width in a lane `width` pixels wide: the rest of the lane past
  /// the stem, never narrower than the desk's.
  static double tagFor(double width) => math.max(tagWidth, width - tagX - 20);
}
