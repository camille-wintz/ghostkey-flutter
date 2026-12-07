import 'package:flutter/widgets.dart';

/// A status mark that gives off its own colour — the desk's `Dot` with
/// `glow-self`: a dot is a live part, so it shines rather than sits.
class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key, this.size = 8, this.glow = true});
  final Color color;
  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: glow ? [BoxShadow(color: color.withValues(alpha: 0.75), blurRadius: 6)] : null,
        ),
      );
}
