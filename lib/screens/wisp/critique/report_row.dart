import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/jobs.dart';
import '../../../ui/press.dart';
import '../../../wisp/pages.dart';

/// One report in the Reports tab: its drawing, its name and what it does.
/// While a run is going the drawing is lit, and a bar and the run's own words
/// stand in for the description.
class ReportRow extends StatelessWidget {
  const ReportRow({
    super.key,
    required this.page,
    required this.onPressed,
    this.running = false,
    this.progress,
    this.status,
  });

  /// The page's own margin, which the tab's head keeps too.
  static const double margin = 24;

  final WispPage page;
  final VoidCallback onPressed;
  final bool running;
  final JobProgress? progress;

  /// Something the report waits on the author for. Its line, whatever else.
  final String? status;

  @override
  Widget build(BuildContext context) {
    final measured = switch (progress) {
      final p? when running && !p.indeterminate => p,
      _ => null,
    };
    final said = progress?.label ?? '';
    final line = status ?? (!running ? page.description : (said.isEmpty ? 'Starting…' : said));
    final short = status != null || running;
    return Press(
      onPressed: onPressed,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: margin, vertical: 8),
        color: pressed ? Ds.veil : const Color(0x00000000),
        child: Row(
          children: [
            _Emblem(page.emblem, lit: running),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          page.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsStyle.ui(const DsStep(16, 22), color: Ds.hi, weight: FontWeight.w600),
                        ),
                      ),
                      if (measured != null && measured.total > 1) ...[
                        const SizedBox(width: 12),
                        Text(
                          '${measured.current} of ${measured.total}',
                          style: DsStyle.ui(DsText.ui, color: Ds.soft),
                        ),
                      ],
                    ],
                  ),
                  if (running)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: _Bar(measured?.fraction.clamp(0, 1).toDouble()),
                    )
                  else
                    const SizedBox(height: 2),
                  Text(
                    line,
                    maxLines: short ? 1 : null,
                    overflow: short ? TextOverflow.ellipsis : null,
                    style: DsStyle.ui(const DsStep(14, 20), color: status != null ? Ds.accent : Ds.low),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Emblem extends StatelessWidget {
  const _Emblem(this.emblem, {required this.lit});
  final ReportEmblem emblem;
  final bool lit;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(DsGeom.radius),
      boxShadow: [
        if (lit) BoxShadow(color: emblem.light.withValues(alpha: 0.45), blurRadius: 18, blurStyle: BlurStyle.outer),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(DsGeom.radius),
      child: SvgPicture.asset(
        'assets/wisp/emblems/${emblem.name}.svg',
        width: 48,
        height: 48,
        excludeFromSemantics: true,
      ),
    ),
  );
}

/// [fraction] is null while the run cannot say: the whole track, dimly lit.
class _Bar extends StatelessWidget {
  const _Bar(this.fraction);
  final double? fraction;

  @override
  Widget build(BuildContext context) => Container(
    height: 4,
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(color: Ds.edge, borderRadius: BorderRadius.circular(DsGeom.radiusRound)),
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: fraction ?? 1),
      duration: const Duration(milliseconds: 500),
      builder: (context, width, _) => FractionallySizedBox(
        widthFactor: width,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fraction == null ? Ds.accentMix(45) : Ds.accent,
            borderRadius: BorderRadius.circular(DsGeom.radiusRound),
            boxShadow: [BoxShadow(color: Ds.accentMix(45), blurRadius: 12)],
          ),
        ),
      ),
    ),
  );
}
