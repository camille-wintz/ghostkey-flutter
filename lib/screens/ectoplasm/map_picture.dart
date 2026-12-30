import 'package:flutter/material.dart';

import '../../ectoplasm/map_ink.dart';

/// A map's picture on the void: no frame, its edges fading out. By [night] it
/// is darkened and the day shows only through [lights], each a point in the
/// picture's own box and a radius.
class MapPictureView extends StatelessWidget {
  const MapPictureView({
    super.key,
    required this.image,
    required this.size,
    this.night = false,
    this.lights = const [],
    this.fadeTop = 0.09,
    this.fadeBottom = 0.07,
    this.fadeSides = false,
  });
  final ImageProvider image;
  final Size size;
  final bool night;
  final List<({Offset at, double radius})> lights;

  /// The share of the height each edge fades over.
  final double fadeTop;
  final double fadeBottom;
  final bool fadeSides;

  @override
  Widget build(BuildContext context) {
    final day = Image(image: image, fit: BoxFit.fill, gaplessPlayback: true, excludeFromSemantics: true);
    Widget picture = night
        ? Stack(
            fit: StackFit.expand,
            children: [
              ColorFiltered(colorFilter: MapInk.nightFilter, child: day),
              for (final light in lights) _Light(day: day, size: size, at: light.at, radius: light.radius),
            ],
          )
        : day;
    picture = _faded(picture, Alignment.topCenter, Alignment.bottomCenter, fadeTop, fadeBottom);
    if (fadeSides) picture = _faded(picture, Alignment.centerLeft, Alignment.centerRight, 0.09, 0.09);
    return picture;
  }

  static Widget _faded(Widget child, Alignment begin, Alignment end, double first, double last) {
    const clear = Color(0x00000000);
    const full = Color(0xFF000000);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: LinearGradient(
        begin: begin,
        end: end,
        stops: [0, first, 1 - last, 1],
        colors: [first > 0 ? clear : full, full, full, last > 0 ? clear : full],
      ).createShader,
      child: child,
    );
  }
}

/// The picture as it was painted, through one soft circle.
class _Light extends StatelessWidget {
  const _Light({required this.day, required this.size, required this.at, required this.radius});
  final Widget day;
  final Size size;
  final Offset at;
  final double radius;

  @override
  Widget build(BuildContext context) => Positioned(
    left: at.dx - radius,
    top: at.dy - radius,
    width: radius * 2,
    height: radius * 2,
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: const RadialGradient(
        stops: [0.35, 0.98],
        colors: [Color(0xFF000000), Color(0x00000000)],
      ).createShader,
      child: ClipRect(
        // Inside the mask's own edge, which on a phone falls between pixels
        // and would let a hairline of day through.
        clipper: const _Inset(1),
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: Transform.translate(offset: Offset(radius - at.dx, radius - at.dy), child: day),
        ),
      ),
    ),
  );
}

class _Inset extends CustomClipper<Rect> {
  const _Inset(this.by);
  final double by;

  @override
  Rect getClip(Size size) => (Offset.zero & size).deflate(by);

  @override
  bool shouldReclip(_Inset old) => old.by != by;
}
