import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../ui/text.dart';
import '../../veil/cast.dart';

/// The cast's heading: the wall named large, with how many of its cards are
/// turned over said softly under it — a reading, not a count of records.
class CastHead extends StatelessWidget {
  const CastHead({super.key, required this.count});

  final CastCount count;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Eyebrow('World bible'),
      const SizedBox(height: 6),
      const BrandTitle('The cast', size: BrandTitleSize.hero),
      const SizedBox(height: 6),
      Text(
        count.turned == count.total ? 'Every card turned over.' : '${count.turned} of ${count.total} turned over.',
        style: DsStyle.prose(const DsStep(18, 26), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
      ),
    ],
  );
}
