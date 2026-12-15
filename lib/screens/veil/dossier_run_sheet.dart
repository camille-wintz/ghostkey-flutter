import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/dot.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../veil/dossier_build.dart';
import 'breathing_dot.dart';

/// Follow a card's fill from the book in a sheet: the name large, what the
/// run is doing in italic, the steps it has taken, and its own summary once
/// it lands. The run writes the dossier, the GMC and the portrait itself;
/// this only follows it, and closing it leaves the run going. The desk's
/// `DossierRunScreen`.
Future<void> showDossierRunSheet(BuildContext context, {required DossierTarget target, required String name}) =>
    showGkSheet<void>(
      context,
      builder: (context) => _DossierRunSheet(target: target, name: name),
    );

class _DossierRunSheet extends ConsumerWidget {
  const _DossierRunSheet({required this.target, required this.name});
  final DossierTarget target;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(dossierBuildProvider(target));
    final working = run.building;
    final failed = run.error != null;
    final line = working
        ? 'Reading every page that names $name…'
        : failed
        ? run.error!
        : (run.summary ?? 'The card is filled in.');
    final glyph = name.trim().isEmpty ? '' : name.trim().characters.first.toUpperCase();

    return Stack(
      children: [
        Positioned(
          top: -36,
          right: -6,
          child: ExcludeSemantics(
            child: Text(glyph, style: DsStyle.prose(const DsStep(220, 220), color: Ds.accentMix(8))),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (working)
                    const BreathingDot(size: 10)
                  else
                    Dot(size: 10, color: failed ? Ds.destructive : Ds.done),
                  const SizedBox(width: 12),
                  Eyebrow('From the book', color: Ds.mid),
                ],
              ),
              const SizedBox(height: 20),
              BrandTitle(name),
              const SizedBox(height: 10),
              Text(
                line,
                style: DsStyle.prose(const DsStep(20, 28), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
              if (run.steps.isNotEmpty) ...[
                const SizedBox(height: 20),
                for (final (i, step) in run.steps.indexed) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _StepRow(label: step, current: working && i == run.steps.length - 1),
                ],
              ],
              const SizedBox(height: 22),
              if (working) ...[
                UiText('You can leave this sheet. The card fills in either way.', step: DsText.ui, color: Ds.low),
                const SizedBox(height: 16),
                GkButton(
                  label: 'Keep working',
                  variant: ButtonVariant.outline,
                  wide: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ] else
                GkButton(label: 'See the card', wide: true, onPressed: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ],
    );
  }
}

/// One thing the run said it was doing: lit and breathing while it is, a
/// settled dot once it has moved on.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.current});
  final String label;
  final bool current;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (current) const BreathingDot(semanticLabel: 'Working') else Dot(color: Ds.done, semanticLabel: 'Done'),
      const SizedBox(width: 12),
      Expanded(
        child: Text(label, style: DsStyle.ui(DsText.body, color: current ? Ds.hi : Ds.soft)),
      ),
    ],
  );
}
