import '../server/dto/projects.dart';
import '../server/dto/wisp.dart';

// What each Wisp run is gated on and counted against. The capability ids and
// quota features are the server's (`billing/access/policy.ts`,
// `billing/quota/policy.ts`); the desk reads the same ones.

const String analysisCapability = 'wisp.book_analysis';

/// One chapter read by an editor (every plan, paid at spend).
const String chapterCritiqueCapability = 'wisp.chapter_critique';

/// The developmental edit: the whole book read as one (Standard).
const String devEditCapability = 'wisp.dev_edit_book';

/// The wire ids of the two critiques.
const String chapterCritiqueAnalysis = 'chapter';
const String devEditAnalysis = 'dev_edit';
const String outlineCapability = 'phantom.reverse_outline';

/// One chapter checked against everything before it (Basic).
const String continuityCapability = 'phantom.continuity';

/// The whole book (Standard).
const String continuityBookCapability = 'phantom.continuity_book';

/// Below it, the reports read back as previews and each is made once: a
/// forced re-read is refused (`ghostkey-server` `lib/wisp/preview.ts`).
const String fullReportsCapability = 'wisp.full_reports';
const String fullReportsLabel = 'Whole Wisp reports';

const String outlineQuotaFeature = 'reverse_outline';
const String continuityQuotaFeature = 'continuity';

/// Said beside a "Find plot holes" button while its estimate is still being
/// read (the desk's wisp/tasks/continuity/costNote.ts says the same). A run
/// is charged what it reads.
const String continuityCostNote = "Charged for what it reads: a long book read whole can use most of a week's credits.";

/// The line under a run button: what this run is expected to cost, and why a
/// re-run costs less (the desk's `continuityCostLine`).
String continuityCostLine(ContinuityEstimate? estimate) {
  if (estimate == null) return continuityCostNote;
  final credits = 'About ${estimate.credits} ${estimate.credits == 1 ? 'credit' : 'credits'}';
  final cached = estimate.chaptersCached;
  final read = estimate.chaptersRead;
  if (cached == 0) return '$credits.';
  final already = cached == read
      ? 'every chapter it needs was read before'
      : '$cached of $read chapters were read before';
  return '$credits: $already, so this run costs less.';
}

/// Above a plot-holes report the book has moved on from (the desk's
/// wisp/tasks/continuity/staleNote.ts says the same): the report is kept, and
/// this says how far behind it is.
String continuityStaleLine(int changedChapters) {
  const again = 'Run it again to check the book as it is now.';
  if (changedChapters == 0) return 'Your book has changed since this check. $again';
  final chapters = changedChapters == 1 ? '1 chapter has' : '$changedChapters chapters have';
  return 'This check was read before your latest edits: $chapters changed since. $again';
}

const String lineEditQuotaFeature = 'edit_pass';

/// The counter an analysis spends, each on its own, paid at what it spends.
/// Free has none of them since 2026-10-09: `analysisCapability` is Basic's.
String analysisQuotaFeature(AnalysisId analysis) => '${analysis.wire}_analysis';

/// The floor under a pass that reads the whole book: the reverse outline,
/// continuity and the three analyses. The server refuses them under it
/// (`manuscript_too_short`, `ghostkey-server` `lib/jobs/registry.ts`) and the
/// desk withholds them at the same number (`shared/manuscriptSize.ts`).
const int wholeBookMinWords = 500;

const String wholeBookTooShort = 'These read the whole book, so they open at 500 words.';

/// The book's length, or null while any chapter's count is unknown — a gate
/// must never read "not known here" as an empty book.
int? manuscriptWords(List<ChaptersListEntry> chapters) {
  var total = 0;
  for (final chapter in chaptersInTree(chapters)) {
    final words = chapter.wordCount;
    if (words == null) return null;
    total += words;
  }
  return total;
}

/// Whether the book has nothing in it to read: no chapters, or only blank
/// ones — a book started on the phone has its first chapter before a word.
bool bookIsEmpty(ProjectFull? project) => project != null && manuscriptWords(project.chapters) == 0;

/// Whether the whole-book passes are withheld: known, and under the floor.
bool tooShortForWholeBook(ProjectFull? project) {
  final words = project == null ? null : manuscriptWords(project.chapters);
  return words != null && words < wholeBookMinWords;
}
