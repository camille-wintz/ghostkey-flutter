import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import '../../veil/cast.dart';
import '../../veil/entity_interview.dart';
import '../../veil/roster.dart';
import 'veil_door.dart';

/// The rounds an author can pick once the card is made — each one focus,
/// asked for as long as they like and left by coming back here. The desk's
/// `BibleInterviewRounds`.
class InterviewRounds extends StatelessWidget {
  const InterviewRounds({
    super.key,
    required this.interview,
    required this.entity,
    required this.glance,
    required this.onPick,
    required this.onDone,
  });

  final EntityInterview interview;
  final BibleEntity entity;
  final List<DossierGlanceItem> glance;
  final ValueChanged<InterviewCourse> onPick;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final name = titleCase(entity.name);
    final magic = entity.type == BibleEntityType.magic;
    final answers = answersIn(entity.notes);
    final filled = gmcFilled(entity, glance);
    final busy = interview.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BrandTitle('Where next with $name?', size: BrandTitleSize.hero),
        const SizedBox(height: 12),
        Text(
          'Pick one, answer as many as you like, and come back here for another.',
          style: DsStyle.prose(const DsStep(19, 28), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 28),
        VeilDoor(
          primary: true,
          title: magic ? 'Deepen the history' : 'Deepen the backstory',
          text: magic ? 'Where it came from, and what it has cost the world.' : 'Where they come from, and what the years did to them.',
          note: switch (answers) {
            0 => 'Nothing answered yet',
            1 => '1 answer so far',
            _ => '$answers answers so far',
          },
          disabled: busy,
          onPressed: () => onPick(InterviewCourse.backstory),
        ),
        if (entity.type == BibleEntityType.character) ...[
          const SizedBox(height: 12),
          VeilDoor(
            title: 'Goal, motivation, conflict',
            text: 'What they want, why, and what stands in the way.',
            note: '$filled of $gmcCells filled',
            footer: _Filled(fraction: filled / gmcCells),
            disabled: busy,
            onPressed: () => onPick(InterviewCourse.gmc),
          ),
        ],
        const SizedBox(height: 12),
        VeilDoor(
          title: 'Lighter questions',
          text: magic ? 'How it sounds, smells and feels, the things only you would know.' : 'Habits, tastes, the things only you would know.',
          note: 'One line each',
          disabled: busy,
          onPressed: () => onPick(InterviewCourse.light),
        ),
        if (interview.error case final error?) ...[
          const SizedBox(height: 14),
          UiText(error, step: DsText.ui, color: Ds.destructive),
        ],
        const SizedBox(height: 22),
        GkButton(label: 'Done for now', variant: ButtonVariant.outline, wide: true, disabled: busy, onPressed: onDone),
      ],
    );
  }
}

/// How much of the GMC is filled, as a short lit bar.
class _Filled extends StatelessWidget {
  const _Filled({required this.fraction});
  final double fraction;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: SizedBox(
      height: 4,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: Ds.veilHi)),
          FractionallySizedBox(
            widthFactor: fraction.clamp(0, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Ds.attention,
                boxShadow: [BoxShadow(color: Ds.attention.withValues(alpha: 0.6), blurRadius: 8)],
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
  );
}
