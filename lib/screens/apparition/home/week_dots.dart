import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../ds/tokens.dart';
import '../../../rewards/providers.dart';
import '../../../server/dto/rewards.dart';
import '../../../ui/dot.dart';

/// The week as a walk toward its cat: one dot per day the week asks for, gold
/// once that day counted, and at the end of the row the shape of a cat still
/// to earn. The server draws the cat at random from the ones the author lacks,
/// so the shape is a cat still out there, not a promise of which.
///
/// The figures under it say the same in words, so this is decoration to a
/// screen reader.
class WeekDots extends ConsumerWidget {
  const WeekDots({super.key, required this.week});
  final RewardWeek week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(catsProvider).value;
    final owned = {for (final cat in cats ?? const <Cat>[]) cat.catId};
    final next = week.catEarned || cats == null
        ? null
        : ref.watch(catCatalogueProvider).value?.where((cat) => !owned.contains(cat.catId)).firstOrNull;

    return ExcludeSemantics(
      child: SizedBox(
        height: 36,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 14,
          children: [
            for (var day = 0; day < week.required; day++)
              Dot(size: 12, color: day < week.ticked ? Ds.attention400 : Ds.edgeHi, glow: day < week.ticked),
            if (next != null)
              SvgPicture.string(
                next.silhouette,
                width: 36,
                height: 36,
                colorFilter: ColorFilter.mode(Ds.edgeHi, BlendMode.srcIn),
              ),
          ],
        ),
      ),
    );
  }
}
