import '../server/dto/projects.dart';
import '../server/dto/wisp.dart';

// The chapter critique and the developmental edit as the phone reads them:
// what each focus is called, how a check's state is worded, and the order a
// report is read in. The desk's wisp/tasks/dev-edit/focus.ts and
// critique/sections.ts say the same.

/// Each focus as the report titles it. Which ones a report has, and in what
/// order, is the server's.
String focusTitle(String focus) => switch (focus) {
  'genre' => 'Genre expectations',
  'pacing' => 'Pacing',
  'satisfaction' => 'Reader satisfaction',
  'attention' => 'Where the reader might wander',
  'prose' => 'Prose',
  'theme' => 'Theme',
  'originality' => 'Originality and artistic development',
  'worldbuilding' => 'Worldbuilding',
  'hook' => 'What the hook promises',
  'question' => "The first chapter's question",
  'faster' => 'Hooking the reader sooner',
  'prologue' => 'The prologue',
  'chapter_hook' => "The chapter's first lines",
  'description' => 'Descriptions',
  'pov' => 'Point of view',
  'showing' => 'Show and tell',
  'rhythm' => 'Scene rhythm',
  'ending' => "The chapter's last lines",
  _ => focus,
};

/// A focus in a line, under its title.
String? focusLine(String focus) => switch (focus) {
  'genre' => 'What the shelf promises, and what the book keeps.',
  'pacing' => 'How hard the story pulls the reader forward.',
  'satisfaction' => 'Whether the ending pays what the book promised.',
  'attention' => 'The stretches where a reader might put it down.',
  'prose' => 'How the sentences carry the story.',
  'theme' => 'What the book is about underneath.',
  'originality' => 'What only this book does, and where it could go further.',
  'worldbuilding' => 'How the world reads, and what makes it ring true.',
  'chapter_hook' => 'How the chapter takes hold of the reader.',
  'description' => 'What the reader sees, and when.',
  'pov' => 'Whose eyes the chapter sees through, and where it slips.',
  'showing' => 'What the reader is shown, and what they are told.',
  'rhythm' => 'How its scenes move, pause and turn.',
  'ending' => 'What it leaves the reader wanting.',
  _ => null,
};

/// A margin note's focus in a word or two (the desk's `FOCUS_SHORT`).
String focusShort(String focus) => switch (focus) {
  'genre' => 'Genre',
  'satisfaction' => 'Satisfaction',
  'attention' => 'Attention',
  'originality' => 'Originality',
  'hook' => 'Hook',
  'question' => 'Question',
  'faster' => 'Sooner',
  'prologue' => 'Prologue',
  'chapter_hook' => 'First lines',
  'description' => 'Description',
  'pov' => 'POV',
  'showing' => 'Show / tell',
  'rhythm' => 'Rhythm',
  'ending' => 'Last lines',
  _ => focusTitle(focus),
};

/// A check's own word.
String checkLabel(CheckStatus status) => switch (status) {
  CheckStatus.fits => 'Fits',
  CheckStatus.consider => 'Worth a thought',
  CheckStatus.flag => 'Flag',
};

/// What a section's state is called over its title: the check's word,
/// except a flag, which is where to start.
String sectionEyebrow(CheckStatus status) => switch (status) {
  CheckStatus.flag => 'Look at this first',
  _ => checkLabel(status),
};

/// The sections problems first — flags, then what is worth a thought, then
/// what fits — keeping the server's order within each.
List<CritiqueSection> orderSections(List<CritiqueSection> sections) {
  final indexed = sections.indexed.toList()
    ..sort((a, b) {
      final byState = a.$2.state.index.compareTo(b.$2.state.index);
      return byState != 0 ? byState : a.$1.compareTo(b.$1);
    });
  return [for (final (_, s) in indexed) s];
}

/// The margin note to quote beside a focus: one pinned to a passage when
/// there is one.
CritiqueNote? noteFor(List<CritiqueNote> notes, String focus) {
  final mine = notes.where((n) => n.focus == focus);
  return mine.where((n) => n.quote != null).firstOrNull ?? mine.firstOrNull;
}

/// "About N credits", or null while the estimate is unknown.
String? creditsLine(AnalysisEstimate? estimate) {
  final credits = estimate?.credits;
  if (credits == null) return null;
  return 'About $credits ${credits == 1 ? 'credit' : 'credits'}';
}

/// The pages a chapter critique numbers and picks from: the book's
/// chapters in reading order, front matter and Part titles aside.
List<DocumentSummary> critiqueChapters(List<ChaptersListEntry> tree) =>
    chaptersInTree(tree).where((c) => c.kind == DocumentKind.chapter && c.element == null).toList();

/// The chapter a critique opens on: the one the author was last in, else
/// the first. A blank chapter is passed over while another has words.
DocumentSummary? openingChapter(List<DocumentSummary> chapters, String? activeFilename) {
  final written = chapters.where((c) => c.wordCount != 0);
  final from = written.isEmpty ? chapters : written;
  return from.where((c) => c.filename == activeFilename).firstOrNull ?? from.firstOrNull;
}
