import 'package:flutter/widgets.dart';

import 'ambient_motion.dart';

/// The slow breath of a lit thing — Apparition's moon, the latest cat's halo:
/// opacity and a little scale, nothing else. The desk's `animate-breathe`.
/// Still when the phone asks for less movement or another route covers it.
class Breathe extends StatefulWidget {
  const Breathe({super.key, this.period = const Duration(milliseconds: 7500), required this.child});

  /// One whole breath, in and out.
  final Duration period;
  final Widget child;

  @override
  State<Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<Breathe> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: widget.period ~/ 2);
  late final Animation<double> _eased = CurvedAnimation(parent: _breath, curve: Curves.easeInOut);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moving = ambientMotion(context);
    if (moving && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    } else if (!moving && _breath.isAnimating) {
      _breath.stop();
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 0.85).animate(_eased),
        child: ScaleTransition(scale: Tween<double>(begin: 1, end: 1.06).animate(_eased), child: widget.child),
      ),
    );
  }
}
