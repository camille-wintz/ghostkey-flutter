import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../backdrop/ambient_motion.dart';

/// The picture over "What is this conversation for?": a small ghost reading
/// inside a crystal ball. It runs behind the title bar to the top of the screen
/// and moves up with the intro over it, which scrolls on [scroll]. The ghost
/// floats, the flame flickers and two stars twinkle; all of it still when the
/// phone asks for less movement.
///
/// The layers are the design's own drawing, cut where something moves
/// (`assets/phantom/`, the same files the phone web draws).
class PhantomScene extends StatefulWidget {
  const PhantomScene({super.key, required this.scroll});
  final ScrollController scroll;

  /// The picture's own ground: either side of it on a tablet, and what comes up
  /// behind the title bar as the picture moves under it.
  static const Color ground = Color(0xFF1B2236);

  /// The files' own size, and the widest a tablet draws them.
  static const Size _file = Size(390, 400);
  static const double _maxWidth = 480;

  static double _widthIn(BuildContext context) => min(MediaQuery.sizeOf(context).width, _maxWidth);

  /// What the title bar covers of it, under the status bar.
  static const double bar = 54;

  /// How far down the screen the picture reaches.
  static double heightIn(BuildContext context) => _widthIn(context) * _file.height / _file.width;

  @override
  State<PhantomScene> createState() => _PhantomSceneState();
}

class _PhantomSceneState extends State<PhantomScene> with SingleTickerProviderStateMixin {
  /// The ghost's 5 s, the stars' 4 s and the flame's 2.4 s all fit in it whole.
  static const int _loopSeconds = 60;
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _loopSeconds),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving = ambientMotion(context);
    if (moving && !_time.isAnimating) _time.repeat();
    if (!moving && _time.isAnimating) _time.stop();
    if (!moving) _time.value = 0;
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// 0 at rest, 1 halfway through a [period], eased both ways.
  double _swing(double period, {double late = 0}) =>
      (1 - cos((_time.value * _loopSeconds + late) / period * 2 * pi)) / 2;

  /// How far the intro over it has scrolled.
  double get _offset => widget.scroll.positions.length == 1 ? widget.scroll.offset : 0;

  Widget _layer(String name) =>
      RepaintBoundary(child: SvgPicture.asset('assets/phantom/$name.svg', excludeFromSemantics: true));

  Widget _moving(String name, Widget Function(Widget layer) draw) =>
      AnimatedBuilder(animation: _time, builder: (context, layer) => draw(layer!), child: _layer(name));

  Widget _star(String name, {double late = 0}) => _moving(
    name,
    (layer) => Opacity(
      opacity: 1 - 0.55 * _swing(4, late: late),
      child: layer,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final width = PhantomScene._widthIn(context);
    final scale = width / PhantomScene._file.width;
    return ListenableBuilder(
      listenable: widget.scroll,
      builder: (context, picture) => Stack(
        children: [
          Transform.translate(offset: Offset(0, -_offset), child: picture),
          // Its ground comes up behind the title as the ghost moves under it.
          Container(
            height: MediaQuery.paddingOf(context).top + PhantomScene.bar,
            color: PhantomScene.ground.withValues(alpha: (_offset / 40).clamp(0, 1)),
          ),
        ],
      ),
      child: Semantics(
        image: true,
        label: 'A small ghost reads a book inside a crystal ball, between a lit candle and a black cat',
        child: Container(
          height: PhantomScene.heightIn(context),
          color: PhantomScene.ground,
          alignment: Alignment.center,
          child: SizedBox(
            width: width,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _layer('room'),
                _star('star-left'),
                _star('star-right', late: 2),
                _moving(
                  'ghost',
                  (layer) => Transform.translate(offset: Offset(0, -5 * scale * _swing(5)), child: layer),
                ),
                _layer('glass'),
                _moving('flame', (layer) {
                  final lean = _swing(2.4);
                  return Transform(
                    // The wick.
                    origin: Offset(60 * scale, 338 * scale),
                    transform: Matrix4.diagonal3Values(1 - 0.06 * lean, 1 + 0.06 * lean, 1),
                    child: layer,
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
