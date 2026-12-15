import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../veil/providers.dart';
import '../../veil/roster.dart';
import '../../ui/press.dart';
import '../../veil/cast.dart';
import 'card_plate.dart';

/// The card's own shape: the desk's 420 × 666 tarot card.
const double castCardAspect = 420 / 666;

/// One character as a collectible card: turned over (their portrait, a frame
/// running blue to gold, the name on its plate, a soft gold light) once they
/// have a portrait, face-down (their back, dealt from the key) until then.
/// Either way the name is on the card. The desk's `CastCard`; a card is a
/// picture, one dark ground in every theme.
///
/// [tilt] is the slight lean a face-down card sits at on the wall; [plate]
/// scales the name plate to the card's size.
class CastCard extends StatelessWidget {
  const CastCard({
    super.key,
    required this.entity,
    required this.seriesId,
    this.deck = CardSet.mystic,
    this.onOpen,
    this.tilt = 0,
    this.plate = const DsStep(14, 18),
    this.showName = true,
    this.lit = false,
  });

  final BibleEntity entity;
  final String? seriesId;

  /// The series' deck, which deals the back a face-down card shows.
  final CardSet deck;
  final VoidCallback? onOpen;

  /// Radians.
  final double tilt;
  final DsStep plate;
  final bool showName;

  /// The accent's light around a face-down card the screen points at.
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final name = titleCase(entity.name);
    final url = isUnlocked(entity) ? seriesAssetUrl(seriesId, entity.imageAssetId) : null;
    final card = AspectRatio(
      aspectRatio: castCardAspect,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Ds.card,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            if (url != null) BoxShadow(color: Ds.cardGoldMix(32), blurRadius: 20, spreadRadius: -2),
            if (lit) BoxShadow(color: Ds.accentMix(40), blurRadius: 18),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null) ...[
              Image.network(url, fit: BoxFit.cover, errorBuilder: (context, _, _) => _back()),
              // The tarot linework belongs to the mystic deck; the contemporary
              // decks show the portrait bare, like their backs.
              if (deck == CardSet.mystic) const _Frame(),
            ] else
              _back(),
            if (showName && url == null && framesName(deck))
              Positioned.fill(child: _FrameName(name: name, step: plate))
            else if (showName)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _PlateSlot(name: name, step: plate),
              ),
          ],
        ),
      ),
    );
    final leaning = tilt == 0 ? card : Transform.rotate(angle: tilt, child: card);
    if (onOpen == null) return leaning;
    return Press(
      onPressed: onOpen,
      semanticLabel: name,
      builder: (context, pressed) =>
          AnimatedScale(duration: DsMotion.duration, scale: pressed ? 0.97 : 1, child: leaning),
    );
  }

  Widget _back() => Image.asset(cardBackFor(entity.key, deck), fit: BoxFit.cover);
}

/// A face-down card's name on a deck whose backs frame it themselves — the
/// cozy ones' cream panel in the middle: no plate, the backs' own ink.
class _FrameName extends StatelessWidget {
  const _FrameName({required this.name, required this.step});
  final String name;
  final DsStep step;

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: 0.52,
      child: Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: DsStyle.prose(step, weight: FontWeight.w500, color: Ds.cardCozyInk),
      ),
    ),
  );
}

/// The plate's place on the card: inset from the sides, a tenth up.
class _PlateSlot extends StatelessWidget {
  const _PlateSlot({required this.name, required this.step});
  final String name;
  final DsStep step;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: 0.8,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CardPlate(name: name, step: step),
    ),
  );
}

/// A turned card's frame: a hairline inset from the edge, the card's blue at
/// the top running to its gold at the bottom, the way the backs are drawn, so
/// a turned card reads as the same object.
class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: CustomPaint(painter: _FramePainter()),
    ),
  );
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Ds.cardBlue, Ds.cardGold],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(5)), paint);
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => false;
}
