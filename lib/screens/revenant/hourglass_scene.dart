import 'package:flutter/widgets.dart';

import '../../ui/scene.dart';

/// The picture over a series with no timelines: an hourglass, the moon's phases
/// strung behind it, under two stars that twinkle (`assets/revenant/`, the same
/// files the phone web draws).
class HourglassScene extends StatelessWidget {
  const HourglassScene({super.key, required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => Scene(
    scroll: scroll,
    ground: const Color(0xFF2F3A4E),
    label: 'An hourglass on a night hillside, with the phases of the moon strung behind it',
    layers: (draw) => [
      draw.still('assets/revenant/scene.svg'),
      draw.star('assets/revenant/star-left.svg'),
      draw.star('assets/revenant/star-right.svg', late: 2),
    ],
  );
}
