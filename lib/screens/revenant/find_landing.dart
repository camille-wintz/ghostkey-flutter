import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/text.dart';

/// No timeline yet: the desk's question, and Find, or, while the book is too
/// short to read ([find] null), when it opens.
class FindLanding extends StatelessWidget {
  const FindLanding({super.key, required this.find, this.status});
  final Widget? find;

  /// What the run says it is doing, or why it stopped.
  final Widget? status;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 40, DsGeom.panelPad, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandTitle('When does it all happen?'),
          const SizedBox(height: 8),
          UiText(
            find != null
                ? 'Find timelines reads the book and lists the timelines in it: the story, its plots, the lives behind it. Pick one and it is laid out here.'
                : 'Find timelines reads the whole book, so it opens at 500 words.',
            color: Ds.mid,
          ),
          if (find != null) ...[const SizedBox(height: 24), find!],
          ?status,
        ],
      ),
    ),
  );
}
