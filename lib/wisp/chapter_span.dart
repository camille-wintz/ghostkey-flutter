/// A run of chapters by place, both ends in it; null is all of them.
typedef ChapterSpan = ({int from, int to});

/// The run after a tap on chapter [i]: the first tap takes it alone, a second
/// takes everything between the two, and tapping the one chapter picked lets
/// it go. A tap on a finished run starts over. `/m/` has the same rule
/// (`rooms/wisp/chapterSpan.ts`).
ChapterSpan? tapChapter(ChapterSpan? span, int i) {
  if (span == null || span.from != span.to) return (from: i, to: i);
  if (span.from == i) return null;
  return i < span.from ? (from: i, to: span.from) : (from: span.from, to: i);
}
