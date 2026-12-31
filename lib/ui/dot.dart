import 'package:flutter/widgets.dart';

import '../ds/tokens.dart';

/// The one dot: a status, a kind, a key — every small round mark of colour.
/// It glows in its own fill unless told not to.
class Dot extends StatelessWidget {
  const Dot({super.key, this.color, this.size = 8, this.glow = true, this.semanticLabel});
  final Color? color;
  final double size;

  /// Off for a dot that is only a place still to fill.
  final bool glow;

  /// Read aloud with this name; without it the dot is decoration.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? Ds.accent;
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        boxShadow: [if (glow) BoxShadow(color: fill.withValues(alpha: 0.75), blurRadius: 6)],
      ),
    );
    return semanticLabel == null ? ExcludeSemantics(child: dot) : Semantics(label: semanticLabel, child: dot);
  }
}
