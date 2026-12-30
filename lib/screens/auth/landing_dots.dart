import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import 'landing_slides.dart';

/// Which page of the opening screen is showing, and a way to any other: the
/// current one is a lit bar, the rest are dots.
class LandingDots extends StatelessWidget {
  const LandingDots({super.key, required this.current, required this.onPick});
  final int current;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final (i, slide) in landingSlides.indexed)
        Semantics(
          selected: i == current,
          child: Press(
            onPressed: () => onPick(i),
            semanticLabel: slide.title,
            builder: (context, pressed) => Container(
              height: DsGeom.row,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              child: AnimatedContainer(
                duration: DsMotion.screenIn,
                curve: Curves.easeOut,
                width: i == current ? 24 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == current ? Ds.accent : (pressed ? Ds.low : Ds.faint),
                  borderRadius: BorderRadius.circular(DsGeom.radiusRound),
                  boxShadow: [if (i == current) BoxShadow(color: Ds.accentMix(70), blurRadius: 10)],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
