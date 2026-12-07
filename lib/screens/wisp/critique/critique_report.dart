import 'package:flutter/material.dart';

import '../../../core/chapter_title.dart';
import '../../../core/dates.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/wisp.dart';
import '../../../ui/text.dart';
import '../../../wisp/critique.dart';
import '../report_preview.dart';
import 'critique_figure.dart';
import 'critique_note_view.dart';
import 'critique_section_view.dart';

/// The editor's report — a chapter critique's or the whole book's
/// developmental edit: the letter, the checks counted, then each focus
/// problems first, and every note from the margin last.
class CritiqueReport extends StatelessWidget {
  const CritiqueReport({super.key, required this.read});
  final AnalysisRead read;

  @override
  Widget build(BuildContext context) {
    final report = read.report!;
    final sections = orderSections(report.sections);
    final checks = [for (final s in report.sections) ...s.checks];
    int count(CheckStatus s) => checks.where((c) => c.status == s).length;
    final letter = report.overview.split(RegExp(r'\n\s*\n')).where((p) => p.trim().isNotEmpty);
    final spansChapters = report.chapters.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiText(
          'Read ${formatShortDate(report.generatedAt)}'
          '${report.chapterCount > 1 ? ' · ${report.chapterCount} chapters' : ''}',
          step: DsText.eyebrow,
          color: Ds.low,
        ),
        const SizedBox(height: 18),
        const BrandTitle("The editor's letter", size: BrandTitleSize.chrome),
        for (final p in letter) ...[
          const SizedBox(height: 12),
          Text(p, style: DsStyle.prose(const DsStep(17, 27), color: Ds.ink)),
        ],
        if (checks.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: CritiqueFigure(value: count(CheckStatus.fits), label: 'reads that fit', color: Ds.done)),
              Expanded(child: CritiqueFigure(value: count(CheckStatus.consider), label: 'worth a thought', color: Ds.attention)),
              Expanded(child: CritiqueFigure(value: count(CheckStatus.flag), label: 'to look at first', color: Ds.destructive)),
            ],
          ),
        ],
        for (final section in sections) ...[
          const SizedBox(height: 32),
          CritiqueSectionView(section: section, note: noteFor(report.marginNotes, section.focus)),
        ],
        if (report.marginNotes.isNotEmpty) ...[
          const SizedBox(height: 36),
          Eyebrow('In the margin · ${report.marginNotes.length}'),
          for (final note in report.marginNotes) ...[
            const SizedBox(height: 10),
            CritiqueNoteView(note: note, chapter: spansChapters ? chapterLabel(note.chapter) : null),
          ],
        ],
        if (read.preview case final cut?) ReportPreview(cut: cut, subject: 'critique'),
      ],
    );
  }
}
