import 'package:flutter/material.dart';

import '../../ds/tokens.dart';

/// A portrait frame with no picture in it yet: the name's initial on the
/// veil, under the accent's wash from the top — the desk's `phantom-wash`
/// behind `BiblePortraitView`'s initial. Fills whatever frame holds it; the
/// frame owns the shape.
class EntityInitial extends StatelessWidget {
  const EntityInitial({super.key, required this.name, required this.size, this.lit = false});

  final String name;
  final double size;

  /// The initial gives off the accent's light, as on the sheet's portrait.
  final bool lit;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ds.veil,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.2,
          colors: [Ds.accentMix(11), Ds.accentMix(0)],
          stops: const [0, 0.6],
        ),
      ),
      child: Center(
        // Newsreader's line box (ascent 0.735em, descent 0.265em) holds its
        // capitals (0.67em tall) 0.1em above the box's middle; moved down by
        // that, the letter sits on the frame's centre — the desk's
        // `text-box: trim-both cap alphabetic`.
        child: Transform.translate(
          offset: Offset(0, size * 0.1),
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: DsStyle.prose(
              DsStep(size, size),
              color: Ds.faint,
            ).copyWith(shadows: lit ? [Shadow(color: Ds.accentMix(42), blurRadius: 48)] : null),
          ),
        ),
      ),
    ),
  );
}
