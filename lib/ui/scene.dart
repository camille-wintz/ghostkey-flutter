import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../backdrop/ambient_motion.dart';

/// A room's picture at the top of the screen, behind its title bar: 390 × 400
/// drawings laid over each other, back to front. It moves up with the page over
/// it, which scrolls on [scroll] and stands its content clear with
/// [spaceIn], under a `RoomTitleBar` with `overArt`. What moves in it is still
/// when the phone asks for less movement.
class Scene extends StatefulWidget {
  const Scene({super.key, required this.scroll, required this.ground, required this.label, required this.layers});
  final ScrollController scroll;

  /// The drawing's own ground: either side of it on a tablet, and what comes up
  /// behind the title bar as the picture moves under it.
  final Color ground;

  /// The picture in words, for a screen reader.
  final String label;
  final List<Widget> Function(SceneLayers draw) layers;

  /// The files' own size, and the widest a tablet draws them.
  static const Size _file = Size(390, 400);
  static const double _maxWidth = 480;

  static double _widthIn(BuildContext context) => min(MediaQuery.sizeOf(context).width, _maxWidth);

  /// What the title bar covers of it, under the status bar.
  static const double bar = 54;

  /// How far down the screen the picture reaches.
  static double heightIn(BuildContext context) => _widthIn(context) * _file.height / _file.width;

  /// What a page under the title bar leaves for the picture. [top] is the
  /// status bar's height, which a page inside a SafeArea no longer reads.
  static double spaceIn(BuildContext context, {double? top}) =>
      max(0, heightIn(context) - (top ?? MediaQuery.paddingOf(context).top) - bar);

  @override
  State<Scene> createState() => _SceneState();
}

/// What a scene draws its layers with.
class SceneLayers {
  const SceneLayers._(this._time, this.scale);
  final Animation<double> _time;

  /// The drawing's pixels to the screen's.
  final double scale;

  /// Every period used (2.4, 4, 5, 6 and 9 s) fits in it whole.
  static const int _loopSeconds = 180;

  Widget still(String asset) => RepaintBoundary(child: SvgPicture.asset(asset, excludeFromSemantics: true));

  /// [draw] is given 0 at rest and 1 halfway through a [period] of seconds,
  /// eased both ways.
  Widget moving(String asset, double period, Widget Function(Widget layer, double swing) draw, {double late = 0}) =>
      phased(period, (layer, phase) => draw(layer, (1 - cos(phase * 2 * pi)) / 2), late: late, child: still(asset));

  /// [draw] is given how far through a [period] of seconds it is, 0 to 1, and
  /// 0 at rest: for a movement with steps of its own.
  Widget phased(
    double period,
    Widget Function(Widget layer, double phase) draw, {
    double late = 0,
    required Widget child,
  }) => AnimatedBuilder(
    animation: _time,
    // At rest while nothing moves, whatever it is [late] by.
    builder: (context, layer) => draw(layer!, _time.isAnimating ? (_time.value * _loopSeconds + late) / period % 1 : 0),
    child: child,
  );

  Widget star(String asset, {double late = 0}) => moving(
    asset,
    4,
    (layer, swing) => Opacity(opacity: 1 - 0.55 * swing, child: layer),
    late: late,
  );
}

class _SceneState extends State<Scene> with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: SceneLayers._loopSeconds),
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

  /// How far the page over it has scrolled.
  double get _offset => widget.scroll.positions.length == 1 ? widget.scroll.offset : 0;

  @override
  Widget build(BuildContext context) {
    final width = Scene._widthIn(context);
    return ListenableBuilder(
      listenable: widget.scroll,
      builder: (context, picture) => Stack(
        children: [
          Transform.translate(offset: Offset(0, -_offset), child: picture),
          // Its ground comes up behind the title as the picture moves under it.
          Container(
            height: MediaQuery.paddingOf(context).top + Scene.bar,
            color: widget.ground.withValues(alpha: (_offset / 40).clamp(0, 1)),
          ),
        ],
      ),
      child: Semantics(
        image: true,
        label: widget.label,
        child: Container(
          height: Scene.heightIn(context),
          color: widget.ground,
          alignment: Alignment.center,
          child: SizedBox(
            width: width,
            child: Stack(
              fit: StackFit.expand,
              children: widget.layers(SceneLayers._(_time, width / Scene._file.width)),
            ),
          ),
        ),
      ),
    );
  }
}
