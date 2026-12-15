import 'package:flutter/widgets.dart';

import '../../ui/dot.dart';

/// A [Dot] that breathes: something is working. Holds still when the
/// platform asks for less motion.
class BreathingDot extends StatefulWidget {
  const BreathingDot({super.key, this.color, this.size = 8, this.semanticLabel});
  final Color? color;
  final double size;
  final String? semanticLabel;

  @override
  State<BreathingDot> createState() => _BreathingDotState();
}

class _BreathingDotState extends State<BreathingDot> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = Dot(color: widget.color, size: widget.size, semanticLabel: widget.semanticLabel);
    if (MediaQuery.disableAnimationsOf(context)) return dot;
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.4).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: dot,
    );
  }
}
