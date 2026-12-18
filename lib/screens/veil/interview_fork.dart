import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import 'veil_door.dart';

/// Where the guided sitting ends: the card is made, and the author picks
/// between going deeper and leaving it there. Nothing is lost either way —
/// every answer is already on the card. The desk's `BibleInterviewFork`.
class InterviewFork extends StatelessWidget {
  const InterviewFork({
    super.key,
    required this.interview,
    required this.name,
    required this.type,
    required this.onMore,
    required this.onDone,
  });

  final EntityInterview interview;
  final String name;
  final BibleEntityType type;
  final VoidCallback onMore;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      BrandTitle("That's $name, for now.", size: BrandTitleSize.hero),
      const SizedBox(height: 12),
      Text(
        'Everything you wrote is on the card. You can come back to it whenever you like.',
        style: DsStyle.prose(const DsStep(19, 28), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
      ),
      const SizedBox(height: 28),
      VeilDoor(
        primary: true,
        title: 'More questions',
        text: type == BibleEntityType.magic
            ? 'Go deeper into where it came from, or the small things.'
            : 'Go deeper into their past, what drives them, or the small things.',
        onPressed: onMore,
      ),
      const SizedBox(height: 12),
      VeilDoor(
        title: 'Done',
        text: 'Back to the card. The questions keep.',
        disabled: interview.busy,
        onPressed: onDone,
      ),
      if (interview.drawing) ...[
        const SizedBox(height: 18),
        UiText('Drawing the portrait…', step: DsText.ui, color: Ds.low),
      ],
    ],
  );
}
