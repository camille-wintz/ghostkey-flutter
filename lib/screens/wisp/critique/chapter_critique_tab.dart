import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../access/capability.dart';
import '../../../core/chapter_title.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../store/active_project.dart';
import '../../../ui/button.dart';
import '../../../ui/job_running.dart';
import '../../../ui/lock_notice.dart';
import '../../../ui/page_notice.dart';
import '../../../ui/text.dart';
import '../../../wisp/access.dart';
import '../../../wisp/critique.dart';
import '../../../wisp/providers.dart';
import '../../../wisp/wisp_run.dart';
import '../../phantom/chapter_picker_sheet.dart';
import '../../project/project_root.dart';
import 'chapter_numbers.dart';
import 'critique_card.dart';
import 'critique_report_screen.dart';
import 'tab_head.dart';

/// Where Wisp opens: one chapter read by an editor. The card picks the
/// chapter (its neighbours by number, or any from the list), runs the
/// critique, and opens it once there is one.
class ChapterCritiqueTab extends ConsumerStatefulWidget {
  const ChapterCritiqueTab({super.key, required this.onWholeBook});

  /// To the developmental edit's tab.
  final VoidCallback onWholeBook;

  @override
  ConsumerState<ChapterCritiqueTab> createState() => _ChapterCritiqueTabState();
}

class _ChapterCritiqueTabState extends ConsumerState<ChapterCritiqueTab> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final projectId = ProjectScope.of(context);
    final project = ref.watch(projectProvider(projectId)).value;
    final chapters = project == null ? const <DocumentSummary>[] : critiqueChapters(project.chapters);
    final active = ref.watch(activeProjectProvider.select((s) => s.activeChapter));
    final chapter = chapters.where((c) => c.id == _picked).firstOrNull ?? openingChapter(chapters, active);

    final Widget card;
    if (project == null) {
      card = const SizedBox.shrink();
    } else if (chapter == null) {
      card = const PageNotice('The manuscript has no chapters yet. Add some in Apparition and come back to Wisp.');
    } else {
      card = _card(projectId, chapters, chapter);
    }

    return RefreshIndicator(
      color: Ds.accent,
      backgroundColor: Ds.panel,
      onRefresh: () async {
        ref.invalidate(critiqueProvider);
        ref.invalidate(critiqueEstimateProvider);
      },
      child: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          const TabHead(
            eyebrow: 'Wisp · Editing',
            title: 'What would an editor say?',
            line: 'One chapter at a time, with notes in the margin.',
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: card),
          const SizedBox(height: 14),
          Center(
            child: TextButton.icon(
              onPressed: widget.onWholeBook,
              iconAlignment: IconAlignment.end,
              icon: Icon(LucideIcons.chevronRight, size: 16, color: Ds.accent300),
              label: UiText('Or have the whole book read', step: DsText.ui, color: Ds.accent300, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(String projectId, List<DocumentSummary> chapters, DocumentSummary chapter) {
    final index = chapters.indexOf(chapter);
    final title = chapterTitle(chapter.filename, index);
    final key = (projectId: projectId, analysis: chapterCritiqueAnalysis, chapter: chapter.id);
    final read = ref.watch(critiqueProvider(key));
    final estimate = ref.watch(critiqueEstimateProvider(key)).value;
    final runKey = analysisRunKey(projectId, chapterCritiqueAnalysis);
    final run = ref.watch(wispRunProvider(runKey));
    final gate = ref.watch(capabilityProvider(chapterCritiqueCapability));
    final fullGate = ref.watch(capabilityProvider(fullReportsCapability));
    final hasReport = read.value?.report != null;

    ref.listen(wispRunProvider(runKey), (prev, next) {
      if (next.denial case final denial? when prev?.denial == null) {
        ref.invalidate(accessProvider);
        explainDenial(context, denial, 'Chapter critique');
      }
    });

    void start({required bool again}) {
      if (!gate.granted) return explainLock(context, gate, 'Chapter critique');
      if (again && !fullGate.granted) return explainLock(context, fullGate, fullReportsLabel);
      ref.read(wispRunProvider(runKey).notifier).start({
        'analysis': chapterCritiqueAnalysis,
        'range': {'from': chapter.id, 'to': chapter.id},
        if (again) 'force': true,
      }, tag: chapter.id);
    }

    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CritiqueReportScreen(critique: key, title: title.label),
      ),
    );

    Future<void> pickFromList() async {
      final doc = await showChapterPickerSheet(
        context,
        projectId: projectId,
        attachedDocumentIds: {chapter.id},
        eyebrow: 'Critique a chapter',
      );
      if (doc != null && mounted) setState(() => _picked = doc.id);
    }

    final cost = creditsLine(estimate);
    final runningHere = run.running && (run.tag == null || run.tag == chapter.id);

    return CritiqueCard(
      label: 'Chapter critique',
      ghost: '${index + 1}',
      children: [
        BrandTitle(title.label),
        if (title.title case final name?)
          Text(name, style: DsStyle.prose(const DsStep(17, 24), color: Ds.soft).copyWith(fontStyle: FontStyle.italic)),
        const SizedBox(height: 14),
        UiText(
          'First lines, point of view, showing, scene rhythm and the last lines, with notes in the margin where they land.',
          step: const DsStep(14, 21),
          color: Ds.soft,
        ),
        const SizedBox(height: 16),
        ChapterNumbers(
          indexes: nearbyChapters(index, chapters.length),
          picked: index,
          onPick: (i) => setState(() => _picked = chapters[i].id),
          onAll: pickFromList,
        ),
        const SizedBox(height: 18),
        if (runningHere)
          JobRunning(progress: run.progress, starting: 'Reading the chapter')
        else if (hasReport) ...[
          GkButton(label: 'Read the critique', wide: true, onPressed: open),
          const SizedBox(height: 8),
          GkButton(
            label: 'Critique it again',
            variant: ButtonVariant.outline,
            wide: true,
            disabled: run.running,
            leading: gate.granted && fullGate.granted ? null : Icon(LucideIcons.lock, size: 14, color: Ds.hi),
            onPressed: () => start(again: true),
          ),
        ] else
          GkButton(
            label: 'Critique ${title.label.toLowerCase()}',
            wide: true,
            disabled: run.running,
            leading: gate.granted ? null : Icon(LucideIcons.lock, size: 14, color: Ds.hi),
            onPressed: () => start(again: false),
          ),
        if (run.error case final error? when !run.running && run.denial == null) ...[
          const SizedBox(height: 10),
          UiText(error, step: DsText.ui, color: Ds.destructive, align: TextAlign.center),
        ],
        if (cost != null && !runningHere) ...[
          const SizedBox(height: 8),
          UiText(cost, step: DsText.ui, color: Ds.mid, align: TextAlign.center),
        ],
      ],
    );
  }
}
