import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/plan_markers.dart';
import '../../../ds/tokens.dart';
import '../../../mara/plan_rules.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../ui/dot.dart';
import '../../project/project_root.dart';
import 'home_section.dart';
import 'soft_line.dart';

/// The whole book in one glowing band: every chapter's standing laid end to
/// end, clean grey through the plan ladder's hues, with a line on what is
/// owed and a key of dots under it. Move/delete rows and missing chapters sit
/// out — the band shows where the prose stands, not the plan's bookkeeping.
/// With no chapter standing yet it is one quiet track.
///
/// It reads the STORED plan, as the chapter list's dots do — the plan is held
/// against the manuscript where it is edited (Mara's Chapters), and a home
/// that only shows it never writes it.
class ManuscriptBand extends ConsumerWidget {
  const ManuscriptBand({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(projectPlanProvider(ProjectScope.of(context)));
    // Undrawn until the plan answers: "no standing yet" would be a guess.
    if (!plan.hasValue) return const SizedBox.shrink();
    final rows = plan.value?.chapters ?? const <PlanChapter>[];
    final segments = [
      (label: 'Clean', figure: cleanCount(rows), color: Ds.faint),
      for (final (label, kind) in const [
        ('Line edit', PlanActionKind.lineEdit),
        ('Rewrite', PlanActionKind.rewrite),
        ('To write', PlanActionKind.write),
      ])
        (label: label, figure: owedCount(rows, kind), color: planColor(kind)),
    ];
    final shown = segments.fold(0, (sum, s) => sum + s.figure);

    return HomeSection(
      eyebrow: 'Manuscript',
      lead: SoftLine(standingLine(clean: segments.first.figure, shown: shown)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Container(
            height: 10,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radiusRound)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final s in segments)
                  if (s.figure > 0)
                    Expanded(
                      flex: s.figure,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: s.color,
                          boxShadow: [BoxShadow(color: s.color.withValues(alpha: 0.5), blurRadius: 10)],
                        ),
                      ),
                    ),
              ],
            ),
          ),
          Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              for (final s in segments)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Dot(color: s.color, glow: s.figure > 0),
                    Text('${s.label} ${s.figure}', style: DsStyle.ui(DsText.ui, color: Ds.low)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
