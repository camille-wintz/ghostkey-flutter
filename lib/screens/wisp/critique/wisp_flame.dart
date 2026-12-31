import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../backdrop/ambient_motion.dart';

/// The picture beside the tab's name: a small wisp over a stack of pages, its
/// flame flickering while it floats. Still when the phone asks for less
/// movement.
class WispFlame extends StatefulWidget {
  const WispFlame({super.key});

  @override
  State<WispFlame> createState() => _WispFlameState();
}

class _WispFlameState extends State<WispFlame> with SingleTickerProviderStateMixin {
  static const Size _size = Size(124, 104);

  /// Where the flame stands, which its flicker stretches from.
  static const Offset _wick = Offset(62, 40);

  /// Every period used (2.4, 4 and 5 s) fits in it whole.
  static const int _loopSeconds = 60;

  static final Animatable<double> _ease = CurveTween(curve: Curves.easeInOut);
  static final Animatable<Offset> _flicker = TweenSequence([
    for (final (from, to, weight) in const [
      (Offset(1, 1), Offset(0.95, 1.05), 40.0),
      (Offset(0.95, 1.05), Offset(1.04, 0.97), 30.0),
      (Offset(1.04, 0.97), Offset(1, 1), 30.0),
    ])
      TweenSequenceItem(tween: Tween(begin: from, end: to).chain(_ease), weight: weight),
  ]);

  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _loopSeconds),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving = ambientMotion(context);
    if (moving && !_time.isAnimating) _time.repeat();
    if (!moving) {
      _time.stop();
      _time.value = 0;
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// How far through a [period] of seconds it is, 0 to 1, and 0 at rest.
  double _phase(double period, {double late = 0}) =>
      _time.isAnimating ? (_time.value * _loopSeconds + late) / period % 1 : 0;

  /// 0 at rest and 1 halfway through the [period], eased both ways.
  double _swing(double period, {double late = 0}) => (1 - cos(_phase(period, late: late) * 2 * pi)) / 2;

  Widget _layer(String name) => RepaintBoundary(
    child: SvgPicture.asset('assets/wisp/$name.svg', width: _size.width, height: _size.height, excludeFromSemantics: true),
  );

  Widget _star(String name, {double late = 0}) => AnimatedBuilder(
    animation: _time,
    builder: (context, star) => Opacity(opacity: 1 - 0.55 * _swing(4, late: late), child: star),
    child: _layer(name),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'A small wisp flame hovers over a stack of manuscript pages',
    child: SizedBox.fromSize(
      size: _size,
      child: Stack(
        children: [
          _layer('pages'),
          _star('star-left'),
          _star('star-right', late: 2),
          AnimatedBuilder(
            animation: _time,
            builder: (context, wisp) => Transform.translate(offset: Offset(0, -4 * _swing(5)), child: wisp),
            child: Stack(
              children: [
                _layer('tail'),
                AnimatedBuilder(
                  animation: _time,
                  builder: (context, flame) {
                    final scale = _flicker.transform(_phase(2.4));
                    return Transform(
                      origin: _wick,
                      transform: Matrix4.diagonal3Values(scale.dx, scale.dy, 1),
                      child: flame,
                    );
                  },
                  child: _layer('flame'),
                ),
                _layer('face'),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
