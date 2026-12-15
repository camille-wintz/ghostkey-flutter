import 'package:flutter/widgets.dart';

import '../../ui/button.dart';
import '../../veil/entity_interview.dart';

/// What a step can do, handed down by the interview screen, which owns the
/// typed answer: file it and ask on, skip, move past a step a control of the
/// page answered, stop, or go back to the list of rounds.
typedef InterviewMoves = ({
  VoidCallback next,
  VoidCallback skip,
  void Function({required bool done}) advance,
  VoidCallback stop,
  VoidCallback toRounds,
});

/// The buttons under every question: the step's one main move the width of
/// the screen, and under it, in thumb's reach, a way past the question and a
/// way out — the card for the guided sitting, the list for a round. The
/// desk's `BibleInterviewControls`, stacked for the phone.
class InterviewControls extends StatelessWidget {
  const InterviewControls({
    super.key,
    required this.interview,
    required this.moves,
    required this.primary,
    required this.onPrimary,
    this.primaryDisabled = false,
    this.skippable = true,
  });

  final EntityInterview interview;
  final InterviewMoves moves;
  final String primary;
  final VoidCallback onPrimary;
  final bool primaryDisabled;
  final bool skippable;

  @override
  Widget build(BuildContext context) {
    final busy = interview.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GkButton(label: primary, wide: true, busy: busy, disabled: primaryDisabled, onPressed: onPrimary),
        const SizedBox(height: 10),
        Row(
          spacing: 10,
          children: [
            if (skippable)
              Expanded(
                child: GkButton(
                  label: 'Skip this one',
                  variant: ButtonVariant.outline,
                  wide: true,
                  disabled: busy,
                  onPressed: moves.skip,
                ),
              ),
            Expanded(
              child: GkButton(
                label: interview.guided ? 'Stop here for now' : 'Back to the list',
                variant: ButtonVariant.outline,
                wide: true,
                disabled: busy,
                onPressed: interview.guided ? moves.stop : moves.toRounds,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
