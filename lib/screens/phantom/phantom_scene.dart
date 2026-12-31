import 'package:flutter/widgets.dart';

import '../../ui/scene.dart';

/// The picture over "What is this conversation for?": a small ghost reading
/// inside a crystal ball. The ghost floats, the flame flickers and two stars
/// twinkle.
///
/// The layers are the design's own drawing, cut where something moves
/// (`assets/phantom/`, the same files the phone web draws).
class PhantomScene extends StatelessWidget {
  const PhantomScene({super.key, required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => Scene(
    scroll: scroll,
    ground: const Color(0xFF1B2236),
    label: 'A small ghost reads a book inside a crystal ball, between a lit candle and a black cat',
    layers: (draw) => [
      draw.still('assets/phantom/room.svg'),
      draw.star('assets/phantom/star-left.svg'),
      draw.star('assets/phantom/star-right.svg', late: 2),
      draw.moving(
        'assets/phantom/ghost.svg',
        5,
        (layer, swing) => Transform.translate(offset: Offset(0, -5 * draw.scale * swing), child: layer),
      ),
      draw.still('assets/phantom/glass.svg'),
      draw.moving(
        'assets/phantom/flame.svg',
        2.4,
        (layer, lean) => Transform(
          // The wick.
          origin: Offset(60 * draw.scale, 338 * draw.scale),
          transform: Matrix4.diagonal3Values(1 - 0.06 * lean, 1 + 0.06 * lean, 1),
          child: layer,
        ),
      ),
    ],
  );
}
