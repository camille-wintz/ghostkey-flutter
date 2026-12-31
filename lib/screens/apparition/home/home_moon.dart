import 'package:flutter/widgets.dart';

import '../../../backdrop/breathe.dart';
import '../../../backdrop/glow.dart';
import '../../../ds/tokens.dart';

/// The home's moon: a wash of the accent breathing in the page's top corner,
/// behind the book's name. The desk's `Moon`, as a fraction of the width so
/// it stays a light in a corner rather than the weather.
class HomeMoon extends StatelessWidget {
  const HomeMoon({super.key});

  @override
  Widget build(BuildContext context) {
    final size = (MediaQuery.sizeOf(context).width * 1.1).roundToDouble();
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: -size * 0.42,
          top: -size * 0.36,
          child: Breathe(
            period: const Duration(seconds: 24),
            child: Glow(size: size, color: Ds.accent, opacity: 0.3, mid: (Ds.accent, 0.1, 0.44), falloff: 0.66),
          ),
        ),
      ],
    );
  }
}
