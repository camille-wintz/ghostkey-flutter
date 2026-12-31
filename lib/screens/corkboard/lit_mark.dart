import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';

/// A block's mark — a note's dot, an idea's bar — giving off its own light,
/// with a ring round it when the block is picked.
class LitMark extends StatelessWidget {
  const LitMark({
    super.key,
    required this.color,
    required this.width,
    required this.height,
    this.picked = false,
    this.child,
  });
  final Color color;
  final double width;
  final double height;
  final bool picked;
  final Widget? child;

  /// The mark's own shape, grown by [by] on every side. A shadow's spread
  /// would keep the corner it started with and square the ring off.
  Widget _grown(double by, Color fill, {bool lit = false, Widget? child}) => Positioned(
    left: -by,
    top: -by,
    right: -by,
    bottom: -by,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(height / 2 + by),
        boxShadow: lit ? [BoxShadow(color: fill.withValues(alpha: 0.63), blurRadius: 14)] : null,
      ),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        if (picked) ...[_grown(5, color, lit: true), _grown(3, Ds.void_)],
        _grown(0, color, lit: !picked, child: child),
      ],
    ),
  );
}
