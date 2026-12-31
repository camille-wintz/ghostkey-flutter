import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../ui/scene.dart';

/// The picture over a room with no boards: a small ghost owl in the window of a
/// planchette, on a spirit board. The planchette drifts over the letters, she
/// floats in it, and A, S and K light in turn.
///
/// The layers are the design's own drawing, cut where something moves
/// (`assets/corkboard/`, the same files the phone web draws).
class OwlScene extends StatelessWidget {
  const OwlScene({super.key, required this.scroll});
  final ScrollController scroll;

  static final _ease = CurveTween(curve: Curves.easeInOut);

  /// Degrees one way, then the other, then home.
  static final _drift = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.6).chain(_ease), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 1.6, end: -1.6).chain(_ease), weight: 35),
    TweenSequenceItem(tween: Tween(begin: -1.6, end: 0.0).chain(_ease), weight: 35),
  ]);

  /// Up, down, and dark until the next one's turn is over.
  static final _light = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0).chain(_ease), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0).chain(_ease), weight: 30),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 55),
  ]);

  static const _dir = 'assets/corkboard';

  @override
  Widget build(BuildContext context) => Scene(
    scroll: scroll,
    ground: const Color(0xFF12262A),
    label: 'A small ghost owl looks out through the round window of a planchette, on a spirit board whose letters A, S and K are lit',
    layers: (draw) {
      Widget lit(String letter, {double late = 0}) => draw.phased(
        6,
        (layer, phase) => Opacity(opacity: _light.transform(phase), child: layer),
        late: late,
        child: draw.still('$_dir/lit-$letter.svg'),
      );
      return [
        draw.still('$_dir/room.svg'),
        // Each starts after the last, so it is that much behind.
        lit('a'),
        lit('s', late: 6 - 0.9),
        lit('k', late: 6 - 1.8),
        draw.star('$_dir/star-left.svg'),
        draw.star('$_dir/star-right.svg', late: 2),
        draw.phased(
          9,
          (planchette, phase) {
            final turn = _drift.transform(phase);
            return Transform.rotate(
              angle: turn * pi / 180,
              alignment: Alignment.topLeft,
              origin: const Offset(195, 222) * draw.scale,
              child: Transform.translate(offset: Offset(-3 / 1.6 * turn * draw.scale, 0), child: planchette),
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              draw.still('$_dir/planchette.svg'),
              draw.moving(
                '$_dir/owl.svg',
                5,
                (layer, swing) => Transform.translate(offset: Offset(0, -3.4 * draw.scale * swing), child: layer),
              ),
              draw.still('$_dir/glass.svg'),
            ],
          ),
        ),
        draw.still('$_dir/front.svg'),
        draw.phased(
          2.4,
          (layer, phase) => Transform(
            alignment: Alignment.topLeft,
            origin: const Offset(37, 320) * draw.scale,
            transform: Matrix4.diagonal3Values(_wide.transform(phase), _tall.transform(phase), 1),
            child: layer,
          ),
          child: draw.still('$_dir/flame.svg'),
        ),
      ];
    },
  );

  static final _wide = _flicker(0.94, 1.04);
  static final _tall = _flicker(1.06, 0.96);

  static TweenSequence<double> _flicker(double first, double second) => TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: first).chain(_ease), weight: 40),
    TweenSequenceItem(
      tween: Tween(begin: first, end: second).chain(_ease),
      weight: 30,
    ),
    TweenSequenceItem(tween: Tween(begin: second, end: 1.0).chain(_ease), weight: 30),
  ]);
}
