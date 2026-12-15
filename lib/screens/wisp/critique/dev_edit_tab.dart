import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../access/capability.dart';
import '../../../access/plans.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../ui/button.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/job_running.dart';
import '../../../ui/lock_notice.dart';
import '../../../ui/text.dart';
import '../../../wisp/access.dart';
import '../../../wisp/critique.dart';
import '../../../wisp/providers.dart';
import '../../../wisp/wisp_run.dart';
import '../../project/project_root.dart';
import 'critique_card.dart';
import 'critique_report_screen.dart';
import 'tab_head.dart';

/// What a developmental edit reads for, said on the card before a run. The
/// report's own sections are the intent's; these are its usual ones.
const List<String> _reads = ['Theme', 'Pacing', 'Genre promises', 'Prose', 'What works'];

/// The developmental edit: the whole book read as one, by an editor —
/// Standard, at a flat price confirmed before each run.
class DevEditTab extends ConsumerWidget {
  const DevEditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final project = ref.watch(projectProvider(projectId)).value;
    final chapters = project == null ? const <DocumentSummary>[] : critiqueChapters(project.chapters);
    final key = (projectId: projectId, analysis: devEditAnalysis, chapter: null);
    final read = ref.watch(critiqueProvider(key));
    final estimate = ref.watch(critiqueEstimateProvider(key)).value;
    final runKey = analysisRunKey(projectId, devEditAnalysis);
    final run = ref.watch(wispRunProvider(runKey));
    final gate = ref.watch(capabilityProvider(devEditCapability));
    final fullGate = ref.watch(capabilityProvider(fullReportsCapability));
    final hasReport = read.value?.report != null;
    final tooShort = tooShortForWholeBook(project);
    final words = project == null ? null : manuscriptWords(project.chapters);
    final cost = creditsLine(estimate);

    ref.listen(wispRunProvider(runKey), (prev, next) {
      if (next.denial case final denial? when prev?.denial == null) {
        ref.invalidate(accessProvider);
        explainDenial(context, denial, 'Developmental edit');
      }
    });

    Future<void> start({required bool again}) async {
      if (!gate.granted) return explainLock(context, gate, 'Developmental edit');
      if (again && !fullGate.granted) return explainLock(context, fullGate, fullReportsLabel);
      final go = await showConfirmSheet(
        context,
        eyebrow: 'Developmental edit',
        title: 'Read the whole book?',
        message: [
          'The editor reads every chapter in full, on the best model available.',
          ?(cost == null ? null : '$cost for this book.'),
        ].join(' '),
        confirmLabel: again ? 'Edit it again' : 'Read the whole book',
      );
      if (!go) return;
      await ref.read(wispRunProvider(runKey).notifier).start({'analysis': devEditAnalysis, if (again) 'force': true});
    }

    void open() => unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => CritiqueReportScreen(critique: key, title: 'Developmental edit')),
      ),
    );

    final lock = Icon(LucideIcons.lock, size: 14, color: Ds.hi);

    return RefreshIndicator(
      color: Ds.accent,
      backgroundColor: Ds.panel,
      onRefresh: () async {
        ref.invalidate(critiqueProvider(key));
        ref.invalidate(critiqueEstimateProvider(key));
      },
      child: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          const TabHead(
            eyebrow: 'Wisp · Developmental edit',
            title: 'The whole book, read as one',
            line: 'What already works, and what to develop next.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CritiqueCard(
              label: 'Book critique',
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  children: [
                    Text(words == null ? '—' : _thousands(words), style: DsStyle.prose(const DsStep(52, 56))),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'words across ${chapters.length} ${chapters.length == 1 ? 'chapter' : 'chapters'}',
                        style: DsStyle.prose(const DsStep(17, 24), color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in _reads)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radiusRound)),
                        child: UiText(r, step: DsText.ui, color: Ds.soft),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                UiText(
                  'Read like an editor would: focused on your genre, with notes in the margin beside the passages they are about.',
                  step: const DsStep(14, 21),
                  color: Ds.soft,
                ),
                const SizedBox(height: 20),
                if (run.running)
                  JobRunning(progress: run.progress, starting: 'Reading the book', note: 'A long book takes a while. You can leave; it carries on.')
                else if (hasReport) ...[
                  GkButton(label: 'Read the developmental edit', wide: true, onPressed: open),
                  const SizedBox(height: 8),
                  GkButton(
                    label: 'Edit it again',
                    variant: ButtonVariant.outline,
                    wide: true,
                    disabled: tooShort,
                    leading: gate.granted && fullGate.granted ? null : lock,
                    onPressed: () => start(again: true),
                  ),
                ] else
                  GkButton(
                    label: 'Critique the whole book',
                    wide: true,
                    disabled: project == null || tooShort,
                    leading: gate.granted ? null : lock,
                    onPressed: () => start(again: false),
                  ),
                if (run.error case final error? when !run.running && run.denial == null) ...[
                  const SizedBox(height: 10),
                  UiText(error, step: DsText.ui, color: Ds.destructive, align: TextAlign.center),
                ],
                if (!run.running) ...[
                  const SizedBox(height: 8),
                  UiText(
                    tooShort
                        ? wholeBookTooShort
                        : [if (!gate.granted) 'Part of ${gate.requiredPlan == null ? 'Standard' : planName(gate.requiredPlan!)}', ?cost].join(' · '),
                    step: DsText.ui,
                    color: Ds.mid,
                    align: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
