import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/text.dart';

/// The top of a Wisp tab: the room's label in the accent, the tab's one big
/// line when it has one, and an italic line under it.
class TabHead extends StatelessWidget {
  const TabHead({super.key, required this.eyebrow, this.title, required this.line});
  final String eyebrow;
  final String? title;
  final String line;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(eyebrow, color: Ds.accent300),
        const SizedBox(height: 10),
        if (title case final title?) ...[BrandTitle(title), const SizedBox(height: 10)],
        Text(line, style: DsStyle.prose(const DsStep(17, 25), color: Ds.soft).copyWith(fontStyle: FontStyle.italic)),
      ],
    ),
  );
}
