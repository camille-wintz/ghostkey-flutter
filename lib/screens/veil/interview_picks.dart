import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// A question's quick picks, as chips over the answer box — the free
/// worldbuilding questionnaire's picks, written by the server in the
/// question's language. A tap fills the box, where the author may change the
/// words; the pick the box still holds is lit. The desk's
/// `BibleInterviewPicks`.
class InterviewPicks extends StatelessWidget {
  const InterviewPicks({super.key, required this.picks, required this.answer, required this.enabled});

  final List<String> picks;
  final TextEditingController answer;
  final bool enabled;

  void _choose(String pick) => answer.value = TextEditingValue(
    text: pick,
    selection: TextSelection.collapsed(offset: pick.length),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: answer,
      builder: (context, _) {
        final chosen = answer.text.trim();
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pick in picks)
              Press(
                onPressed: enabled ? () => _choose(pick) : null,
                semanticLabel: pick,
                builder: (context, pressed) {
                  final on = chosen == pick;
                  return AnimatedContainer(
                    duration: DsMotion.duration,
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: on ? Ds.accentMix(12) : (pressed ? Ds.veil : Ds.surf),
                      border: Border.all(color: on ? Ds.accentMix(40) : Ds.edge),
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                    ),
                    child: Text(
                      pick,
                      style: DsStyle.ui(DsText.ui, color: on ? Ds.accent200 : Ds.mid, weight: FontWeight.w600),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
