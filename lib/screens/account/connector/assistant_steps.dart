import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';
import 'assistants.dart';

/// One assistant's steps, and the button that starts them.
class AssistantSteps extends StatelessWidget {
  const AssistantSteps({super.key, required this.assistant, required this.onOpen});
  final Assistant assistant;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          assistant.name,
          style: DsStyle.prose(DsText.prose, color: Ds.hi, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final (index, step) in assistant.steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: UiText('${index + 1}', color: Ds.accent, weight: FontWeight.w600),
                ),
                Expanded(child: UiText(step, color: Ds.soft)),
              ],
            ),
          ),
        const SizedBox(height: 6),
        GkButton(label: assistant.action, wide: true, variant: ButtonVariant.outline, onPressed: onOpen),
        const SizedBox(height: 12),
        UiText(assistant.note, step: DsText.ui, color: Ds.mid),
      ],
    ),
  );
}
