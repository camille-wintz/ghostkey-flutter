import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';

/// The page going out under the dock, at the foot of the room's stack.
class DockFade extends StatelessWidget {
  const DockFade({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    // Starts a little above the dock, whose height the page runs under.
    height: MediaQuery.paddingOf(context).bottom + 48,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Ds.void_.withValues(alpha: 0), Ds.void_],
            stops: const [0, 0.72],
          ),
        ),
      ),
    ),
  );
}
