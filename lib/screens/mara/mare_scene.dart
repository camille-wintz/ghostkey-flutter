import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../ui/scene.dart';

/// The picture over a book with no plot: a small ghost horse in a crystal ball,
/// a thread of story cards in her teeth. She floats with her thread, the charms
/// on the curtain sway and two stars twinkle.
///
/// The layers are the design's own drawing, cut where something moves
/// (`assets/mara/`, the same files the phone web draws).
class MareScene extends StatelessWidget {
  const MareScene({super.key, required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) => Scene(
    scroll: scroll,
    ground: const Color(0xFF2A1A28),
    label:
        'A small ghost horse with a flowing rose mane holds a thread in her teeth, hung with story cards, between two stacks of thread spools',
    layers: (draw) {
      Widget sway(String charm, Offset hook, {double late = 0}) => draw.moving(
        'assets/mara/$charm.svg',
        6,
        (layer, swing) => Transform.rotate(
          angle: (4 * swing - 2) * pi / 180,
          alignment: Alignment.topLeft,
          origin: hook * draw.scale,
          child: layer,
        ),
        late: late,
      );
      Widget float(String part) => draw.moving(
        'assets/mara/$part.svg',
        5,
        (layer, swing) => Transform.translate(offset: Offset(0, -5 * draw.scale * swing), child: layer),
      );
      return [
        draw.still('assets/mara/room.svg'),
        sway('moon', const Offset(90, 22)),
        sway('star', const Offset(66, 34), late: 2),
        sway('key', const Offset(300, 22), late: 2),
        sway('heart', const Offset(326, 34)),
        draw.star('assets/mara/twinkle-left.svg'),
        draw.star('assets/mara/twinkle-right.svg', late: 2),
        float('mare'),
        draw.still('assets/mara/front.svg'),
        float('thread'),
      ];
    },
  );
}
