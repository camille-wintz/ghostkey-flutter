import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/text.dart';

/// The room's name over its first page, with timelines or without.
class TimelinesHead extends StatelessWidget {
  const TimelinesHead({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      const BrandTitle('Timelines', size: BrandTitleSize.hero),
      UiText('What happens, and when', color: Ds.mid),
    ],
  );
}
