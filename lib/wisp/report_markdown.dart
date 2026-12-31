import '../core/chapter_title.dart';
import '../core/words.dart';
import '../server/dto/wisp.dart';
import 'chapter_span.dart';
import 'critique.dart';
import 'pacing_words.dart';

// Each report as markdown — the one text both the note and the PDF are made
// from, so the two never say different things. The desk's
// `analyses/reportMarkdown.ts`, `dev-edit/devEditMarkdown.ts`,
// `continuity/reportMarkdown.ts` and `reverse-outline/outlineMarkdown.ts`,
// word for word.

String _join(Iterable<String> parts) => parts.where((p) => p.isNotEmpty).join('\n\n');

String _bullets(Iterable<String> lines) => lines.map((l) => '- $l').join('\n');

String analysisMarkdown(AnalysisId analysis, AnalysisReport report) => switch (analysis) {
  AnalysisId.theme => themeMarkdown(report),
  AnalysisId.pacing => pacingMarkdown(report),
  AnalysisId.genre => genreMarkdown(report),
};

String themeMarkdown(AnalysisReport r) => _join([
  r.overview,
  for (final theme in r.themes) ...[
    '## ${theme.name}',
    '*${theme.statement}*',
    '**How it works.** ${theme.howItWorks}',
    '**How it develops.** ${theme.development}',
    if (theme.further.isNotEmpty) '**Taking it further.**\n${_bullets(theme.further)}',
    if (theme.chapters.isNotEmpty) 'Most visible in: ${theme.chapters.map(chapterLabel).join(', ')}',
  ],
]);

List<String> _pacingReading(PacingReading r, String heading) {
  List<String> milestone(String title, PacingMilestone? m) =>
      m == null ? const [] : ['$heading $title — ${paceLabel(m.pace)}', '*${milestoneWhere(m)}*', m.reading];
  final resolution = r.resolution;
  return [
    ...milestone(hookTitle, r.hook),
    ...milestone(riseTitle, r.rise),
    if (resolution != null) ...[
      '$heading $resolutionTitle — ${connectionLabel(resolution.connection)}',
      resolution.reading,
      if (resolution.looseEnds.isNotEmpty) '**Left hanging.**\n${_bullets(resolution.looseEnds)}',
    ],
    if (r.tips.isNotEmpty) ...['$heading $tipsTitle', _bullets(r.tips)],
  ];
}

String pacingMarkdown(AnalysisReport r) => _join([
  '## ${r.ranged ? 'These chapters' : 'The book'}',
  r.overview,
  ..._pacingReading(r.reading, '###'),
  if (r.acts.isNotEmpty) '## The acts',
  for (final (i, act) in r.acts.indexed) ...[
    '### ${i + 1}. ${act.name} — ${actSpan(act, ' to ')}',
    act.summary,
    ..._pacingReading(act.reading, '####'),
  ],
]);

String genreMarkdown(AnalysisReport r) => _join([
  r.overview,
  for (final genre in r.genres) ...[
    '## ${genre.name} (${genre.primary ? 'primary' : 'secondary'})',
    genre.why,
    for (final e in genre.expectations) '- **${_statusWord(e.status)}: ${e.expectation}.** ${e.how}',
  ],
]);

String _statusWord(ExpectationStatus status) => switch (status) {
  ExpectationStatus.met => 'Met',
  ExpectationStatus.subverted => 'Subverted',
  ExpectationStatus.notAddressed => 'Not addressed',
};

/// The developmental edit and the chapter critique.
String critiqueMarkdown(AnalysisReport r) => _join([
  r.overview,
  for (final s in r.sections) ...[
    '## ${focusTitle(s.focus)}',
    s.reading,
    if (s.works.isNotEmpty) ...['**What works**', _bullets(s.works)],
    if (s.checks.isNotEmpty)
      _bullets(s.checks.map((c) => '**${c.label}** (${checkLabel(c.status).toLowerCase()}) — ${c.finding}')),
    if (s.suggestions.isNotEmpty) ...['**What to try**', _bullets(s.suggestions)],
  ],
  if (r.marginNotes.isNotEmpty) ...[
    '## In the margins',
    _bullets(
      r.marginNotes.map(
        (n) =>
            '**${chapterLabel(n.chapter)} — ${focusShort(n.focus)}.** '
            '${n.quote == null ? '' : '*“${n.quote}”* '}${n.note}',
      ),
    ),
  ],
]);

String continuityMarkdown(ContinuityReport r) => _join([
  '*${plural(r.chaptersAnalyzed, 'chapter')} analyzed · ${formatWords(r.claimsExtracted)} claims checked · '
      '${r.candidates} candidates, ${r.dismissed} dismissed on verification*',
  if (r.extractionFailures.isNotEmpty)
    '**Warning:** extraction failed for ${r.extractionFailures.map(chapterLabel).join(', ')} — these chapters were not checked.',
  '## Plot holes (${r.hardErrors.length})',
  if (r.hardErrors.isEmpty) 'None found.' else ...r.hardErrors.map(_finding),
  '## Arc-drift notes (${r.arcDrift.length})',
  if (r.arcDrift.isEmpty) 'None found.' else ...r.arcDrift.map(_finding),
]);

String _finding(ContinuityFinding f) {
  final category = f.category.replaceAll('_', ' ');
  final chapter = chapterLabel(f.chapter);
  final prior = f.priorChapter == null ? null : chapterLabel(f.priorChapter!);
  final where = prior != null && f.priorChapter != f.chapter ? '$chapter ↔ $prior' : chapter;
  return _join([
    '### ${f.claim ?? category}${f.verified ? '' : ' *(unverified — treat with caution)*'}',
    '**$category**${f.entity == null ? '' : ' · ${f.entity}'} · $where',
    if (f.quote case final quote?) '> “$quote” — $chapter',
    if (f.priorQuote case final quote?) '> “$quote” — ${prior ?? 'earlier'}',
    f.explanation ?? '',
  ]);
}

/// The detailed outline: a heading per chapter over its summary. Front matter
/// and Part titles keep their place and take no number. [words] adds each
/// chapter's count under its heading, as the desk's PDF has it; [span] keeps a
/// run of them, each under its number in the book.
String outlineMarkdown(List<ChapterOutline> chapters, {bool words = false, ChapterSpan? span}) {
  var number = 0;
  final headings = [for (final c in chapters) c.isElement ? chapterLabel(c.chapter) : _heading(c.chapter, number++)];
  return _join([
    for (final (i, c) in chapters.indexed)
      if (span == null || (i >= span.from && i <= span.to)) ...[
        '## ${headings[i]}',
        if (words && c.wordCount != null) '*${formatWords(c.wordCount!)} words*',
        c.summary,
      ],
  ]);
}

String _heading(String filename, int index) {
  final t = chapterTitle(filename, index);
  return t.title == null ? t.label : '${t.label} — ${t.title}';
}
