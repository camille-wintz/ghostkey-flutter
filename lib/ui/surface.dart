import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import 'press.dart';

/// The house card: content set on one step of the surface ramp. Every card
/// in the app draws through [Surface] (regular) or [LitSurface] (the one
/// highlighted thing on a screen — where you left off, the open chapter, the
/// lead suggestion), so a card reads the same in every room.
///
/// No border: the fill is the separation (lines sparingly). Pass [onPressed]
/// and it becomes a [Press] that lifts a step while held.
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onPressed,
    this.onLongPress,
    this.semanticLabel,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  /// Clip the content to the corner — for a picture that runs to the edge.
  final bool clip;

  @override
  Widget build(BuildContext context) => _SurfaceFrame(
    lit: false,
    padding: padding,
    onPressed: onPressed,
    onLongPress: onLongPress,
    semanticLabel: semanticLabel,
    clip: clip,
    child: child,
  );
}

/// The highlighted card: [Surface] lit from inside — a cornflower-tinted fill,
/// a bloom in its top-left corner and the accent glow around it, so fill and
/// glow agree. One per screen; it is the screen's big thing.
class LitSurface extends StatelessWidget {
  const LitSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onPressed,
    this.onLongPress,
    this.semanticLabel,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final bool clip;

  @override
  Widget build(BuildContext context) => _SurfaceFrame(
    lit: true,
    padding: padding,
    onPressed: onPressed,
    onLongPress: onLongPress,
    semanticLabel: semanticLabel,
    clip: clip,
    child: child,
  );
}

class _SurfaceFrame extends StatelessWidget {
  const _SurfaceFrame({
    required this.lit,
    required this.child,
    required this.padding,
    required this.onPressed,
    required this.onLongPress,
    required this.semanticLabel,
    required this.clip,
  });

  final bool lit;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null && onLongPress == null) return _paint(false);
    return Press(
      onPressed: onPressed,
      onLongPress: onLongPress,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => _paint(pressed),
    );
  }

  Widget _paint(bool pressed) => AnimatedContainer(
    duration: DsMotion.duration,
    clipBehavior: clip ? Clip.antiAlias : Clip.none,
    padding: padding,
    decoration: lit ? _lit(pressed) : _plain(pressed),
    child: child,
  );

  // Washes, not paint: the backdrop's light shows through both. Over the bare
  // window they land on raise / raiseLit, so text keeps its contrast.
  static BoxDecoration _plain(bool pressed) => BoxDecoration(
    color: pressed ? Ds.cardWashHi : Ds.cardWash,
    borderRadius: BorderRadius.circular(DsGeom.radius),
  );

  static BoxDecoration _lit(bool pressed) => BoxDecoration(
    gradient: RadialGradient(
      center: Alignment.topLeft,
      radius: 1.4,
      stops: const [0, 0.6],
      colors: [Ds.accentMix(pressed ? 28 : 20), pressed ? Ds.litWashHi : Ds.litWash],
    ),
    borderRadius: BorderRadius.circular(DsGeom.radius),
    boxShadow: [BoxShadow(color: Ds.accentMix(pressed ? 24 : 16), blurRadius: 32)],
  );
}
