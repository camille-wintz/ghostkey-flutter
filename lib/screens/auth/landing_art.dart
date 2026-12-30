import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'landing_slides.dart';

/// A slide's drawing, standing on the bottom edge of its box so the space under
/// it is the same on every page. Its halo spills past that edge.
class LandingArt extends StatelessWidget {
  const LandingArt({super.key, required this.slide, required this.hero, required this.width, required this.maxHeight});
  final LandingSlide slide;
  final bool hero;
  final double width;
  final double maxHeight;

  /// The files' own size: the opening drawing is taller than the rest.
  static const double _fileWidth = 350;
  double get _fileHeight => hero ? 300 : 260;

  /// Where the lowest base falls, the line every drawing stands on.
  double get _ground => hero ? 286 : 254;

  /// The design's largest, on a 390-wide phone.
  static const double _maxScale = 390 / _fileWidth;

  @override
  Widget build(BuildContext context) {
    final scale = min(min(width / _fileWidth, _maxScale), max(maxHeight, 120) / _ground);
    final height = _fileHeight * scale;
    return SizedBox(
      width: width,
      height: _ground * scale,
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: height,
        child: Transform.translate(
          offset: Offset(0, (_ground - slide.base) * scale),
          child: SvgPicture.asset(
            'assets/landing/${slide.art}.svg',
            width: _fileWidth * scale,
            height: height,
            semanticsLabel: slide.alt,
          ),
        ),
      ),
    );
  }
}
