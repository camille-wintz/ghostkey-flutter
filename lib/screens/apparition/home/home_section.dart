import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/text.dart';

/// One part of Apparition's home: an eyebrow, the line that says what it
/// comes to, content beneath. No box and no rule — space parts the sections.
class HomeSection extends StatelessWidget {
  const HomeSection({super.key, required this.eyebrow, this.lead, this.action, required this.child});
  final String eyebrow;

  /// The section's reading in words, under its name.
  final Widget? lead;

  /// A small trailing affordance beside the heading.
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [Eyebrow(eyebrow), ?lead],
            ),
          ),
          ?action,
        ],
      ),
      const SizedBox(height: 16),
      child,
    ],
  );
}

/// The home's quiet line while something is not there — "Loading…".
class SectionNote extends StatelessWidget {
  const SectionNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: DsStyle.ui(DsText.ui, color: Ds.low)),
  );
}
