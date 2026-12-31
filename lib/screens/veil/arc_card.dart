import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/plots.dart';
import '../../ui/button.dart';
import '../../ui/press.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../veil/arcs.dart';
import 'arc_rail.dart';

/// One arc, read one beat at a time: a board's beat or an outline's paragraph
/// under its title, with its number ghosted behind it, over the whole arc as a
/// rail. The steps sit above the words, so they hold still as beats run long
/// and short. Mara is where it is changed. The desk's `BibleArcPreview`.
class ArcCard extends ConsumerStatefulWidget {
  const ArcCard({super.key, required this.projectId, required this.plot});

  /// The book the arc is in, which may be another of the series.
  final String projectId;
  final Plot plot;

  @override
  ConsumerState<ArcCard> createState() => _ArcCardState();
}

class _ArcCardState extends ConsumerState<ArcCard> {
  /// The beat being read, by its id: one added or moved in Mara leaves the
  /// reader where they were, and one that is gone falls back to the first.
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final key = arcKey(widget.projectId, widget.plot);
    final read = ref.watch(arcBeatsProvider(key));
    final beats = read.value;
    if (beats == null) {
      return Surface(
        child: read.hasError
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText("This arc couldn't be read just now.", color: Ds.mid),
                  const SizedBox(height: 12),
                  GkButton(
                    label: 'Try again',
                    variant: ButtonVariant.outline,
                    onPressed: () => refreshArc(ref, key),
                  ),
                ],
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent),
                  ),
                ),
              ),
      );
    }

    final parts = arcParts(beats);
    final steps = [for (final part in parts) ...part.steps];
    if (steps.isEmpty) return Surface(child: UiText('Nothing is written on this arc in Mara.', color: Ds.mid));
    final found = steps.indexWhere((s) => s.beat.id == _picked);
    final index = found == -1 ? 0 : found;
    final step = steps[index];
    final part = parts.firstWhere((p) => p.steps.contains(step));
    void go(int to) => setState(() => _picked = steps[to].beat.id);

    return Surface(
      clip: true,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned(
            right: 12,
            top: 34,
            child: ExcludeSemantics(
              child: Text(
                '${step.n}',
                style: DsStyle.prose(const DsStep(200, 200), color: Ds.faint.withValues(alpha: 0.35)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Eyebrow('${step.n} of ${steps.length}')),
                    _StepButton(
                      icon: LucideIcons.chevronLeft,
                      label: 'Previous beat',
                      onPressed: index > 0 ? () => go(index - 1) : null,
                    ),
                    _StepButton(
                      icon: LucideIcons.chevronRight,
                      label: 'Next beat',
                      onPressed: index < steps.length - 1 ? () => go(index + 1) : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (part.name.isNotEmpty) ...[Eyebrow(part.name), const SizedBox(height: 8)],
                        if (step.beat.title.isNotEmpty) BrandTitle(step.beat.title),
                        if (step.beat.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            step.beat.text.trim(),
                            style: DsStyle.prose(
                              DsText.prose,
                              color: Ds.soft,
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ArcRail(parts: parts, current: step.n, onPick: (n) => go(n - 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => SizedBox(
      width: DsGeom.row,
      height: DsGeom.row,
      child: Icon(icon, size: 22, color: onPressed == null ? Ds.faint : (pressed ? Ds.hi : Ds.accent)),
    ),
  );
}
