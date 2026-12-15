import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../veil/cast.dart';
import '../../veil/roster.dart';
import 'cast_card.dart';

/// The wall's one ask: the face-down character this book leans on most, with
/// the button that opens their page to turn the card over. Gone once every
/// character has a face. The desk's `BibleNavUnlock`.
class NextToUnlockCard extends StatelessWidget {
  const NextToUnlockCard({super.key, required this.next, required this.seriesId, this.deck = CardSet.mystic, required this.onUnlock});

  final NextToUnlock next;
  final String? seriesId;
  final CardSet deck;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final name = titleCase(next.entity.name);
    final chapters = next.entity.chapters.length;
    return Surface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Eyebrow('Next to unlock', color: Ds.accent300),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 60,
                child: CastCard(entity: next.entity, seriesId: seriesId, deck: deck, tilt: -0.07, showName: false, lit: true),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: DsStyle.prose(const DsStep(19, 26), weight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      chapters > 0
                          ? 'Still face-down. In $chapters ${chapters == 1 ? 'chapter' : 'chapters'}.'
                          : 'Still face-down.',
                      style: _italic(const DsStep(16, 22)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GkButton(label: 'Unlock $name', wide: true, onPressed: onUnlock),
          if (next.waiting > 0) ...[
            const SizedBox(height: 12),
            Text(
              next.waiting == 1 ? 'One more is waiting.' : '${next.waiting} more are waiting.',
              textAlign: TextAlign.center,
              style: _italic(const DsStep(15, 20)),
            ),
          ],
        ],
      ),
    );
  }

  static TextStyle _italic(DsStep step) => DsStyle.prose(step, color: Ds.mid).copyWith(fontStyle: FontStyle.italic);
}
