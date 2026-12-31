import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../backdrop/breathe.dart';
import '../../../core/dates.dart';
import '../../../ds/tokens.dart';
import '../../../rewards/cat_picture.dart';
import '../../../rewards/providers.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import 'cats_screen.dart';
import 'soft_line.dart';

/// The newest cat, large, in a medallion that breathes a slow glow — or,
/// before the first, a cat's shape and how one is earned. Both stand in the
/// same medallion, so the first cat arrives in the frame that has been waiting
/// for it. The whole block is the door to the shelf. The desk's LatestCat.
class LatestCat extends ConsumerWidget {
  const LatestCat({super.key});

  static const double _medallion = 132;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(catsProvider);
    final latest = cats.value?.firstOrNull;
    final placeholder = ref.watch(catCatalogueProvider).value?.firstOrNull;

    return Press(
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CatsScreen())),
      semanticLabel: latest != null ? '${latest.name}, your latest cat — all cats' : 'All cats',
      builder: (context, pressed) => ExcludeSemantics(
        child: AnimatedOpacity(
          duration: DsMotion.duration,
          opacity: pressed ? 0.75 : 1,
          child: Column(
            children: [
              SizedBox.square(
                dimension: _medallion,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(child: Breathe(child: _Halo())),
                    if (latest != null)
                      SizedBox.square(dimension: _medallion * 0.78, child: CatPicture(latest))
                    else if (placeholder != null)
                      SvgPicture.string(
                        placeholder.silhouette,
                        width: _medallion * 0.7,
                        height: _medallion * 0.7,
                        colorFilter: ColorFilter.mode(Ds.raise, BlendMode.srcIn),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Eyebrow('Latest cat'),
              const SizedBox(height: 4),
              if (latest != null) ...[
                Text(
                  latest.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.prose(DsText.title, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(formatShortDate(latest.earnedAt), style: DsStyle.ui(DsText.ui, color: Ds.low)),
              ] else if (cats.hasValue)
                const SoftLine('Write for seven days to earn a cat.', align: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        center: const Alignment(-0.2, -0.3),
        colors: [Color.lerp(Ds.surf, Ds.accent, 0.28)!, Ds.panel],
        stops: const [0, 0.7],
      ),
      boxShadow: [BoxShadow(color: Ds.accentMix(42), blurRadius: 24)],
    ),
  );
}
