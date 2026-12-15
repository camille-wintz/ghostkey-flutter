import 'package:flutter/painting.dart';

/// The album's own inks. Its pages are black paper in every theme, so what
/// is written on them is light in every theme — the desk's `.album-sheet`
/// re-fill of the ink slots, and its leather.
abstract final class AlbumInk {
  static const Color leather = Color(0xFF232B3E);
  static const Color paper = Color(0xFF17181B);
  static const Color hi = Color(0xFFECE8DF);
  static const Color soft = Color(0xFFD6D2C9);
  static const Color mid = Color(0xFFB9B5AD);
  static const Color accent = Color(0xFFA8C0FF);
  static const Color surf = Color(0xFF34353C);

  /// A polaroid's strip is white card in every theme.
  static const Color strip = Color(0xFF181715);

  static Color accentGlow(double alpha) => accent.withValues(alpha: alpha);

  /// The paper's shadow on the page: a print lies on it, it is not lit.
  static const List<BoxShadow> lie = [
    BoxShadow(color: Color(0x80000000), offset: Offset(0, 1), blurRadius: 1),
    BoxShadow(color: Color(0x80000000), offset: Offset(2, 5), blurRadius: 9),
  ];

  /// The frame's paper, a little warm: sepia 0.16, then brightness 0.95.
  static const ColorFilter warm = ColorFilter.matrix([
    0.8577, 0.1169, 0.0287, 0, 0, //
    0.0530, 0.9023, 0.0255, 0, 0,
    0.0413, 0.0812, 0.8179, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}
