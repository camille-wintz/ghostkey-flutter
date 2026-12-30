import 'dart:ui' show Color, ColorFilter;

/// The colours laid over a drawn map. A map is a picture, so none of these is
/// a theme role: by day it is ink on the picture's own paper, by night light
/// on the picture darkened.
abstract final class MapInk {
  /// A route, a place to pick, the ring round a tapped place.
  static const route = Color(0xFF2B48A0);
  static const paper = Color(0xFFF8EFDC);
  static const text = Color(0xFF1D1710);

  /// A present-day map's own paper and ink.
  static const white = Color(0xFFFFFFFF);
  static const print = Color(0xFF16181D);

  /// Behind anything light on a darkened map.
  static const night = Color(0xFF0B1020);

  /// The picture by night: every colour taken down to a third and turned blue.
  static const nightFilter = ColorFilter.matrix([
    0.337, 0.062, 0.016, 0, -14.8, //
    0.052, 0.394, 0.032, 0, -10.7, //
    0.067, -0.047, 0.587, 0, -1, //
    0, 0, 0, 1, 0,
  ]);
}
