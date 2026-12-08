import '../server/dto/projects.dart';
import 'roster.dart';

/// Below this, a gap between two runs is a chapter or two elsewhere; from
/// here on it is the character being gone, which is worth a line.
const _awayWorthSaying = 5;

/// One unbroken stretch of chapters an entity appears in.
class ChapterRun {
  const ChapterRun({required this.range, required this.name, required this.length, required this.awayBefore});

  /// The chapter numbers, in reading order: "7" or "7–10".
  final String range;

  /// The chapter's name, or the first and last of a run.
  final String name;
  final int length;

  /// How many chapters are skipped before this run, when that is worth saying.
  final int awayBefore;
}

/// Where a set of chapter files sits in the book: the unbroken stretches of
/// it, in reading order, with the book's length and how many it is in — the
/// desk's `useChapterRuns`.
({List<ChapterRun> runs, int total, int appearing}) chapterRuns(
  List<DocumentSummary> chapters,
  Iterable<String> filenames,
) {
  final present = filenames.toSet();
  final stretches = <({int from, List<DocumentSummary> items})>[];
  for (final (i, chapter) in chapters.indexed) {
    if (!present.contains(chapter.filename)) continue;
    final last = stretches.lastOrNull;
    if (last != null && last.from + last.items.length == i) {
      last.items.add(chapter);
    } else {
      stretches.add((from: i, items: [chapter]));
    }
  }

  final runs = [
    for (final (i, (:from, :items)) in stretches.indexed)
      () {
        final previous = i > 0 ? stretches[i - 1] : null;
        final skipped = previous == null ? 0 : from - previous.from - previous.items.length;
        final first = chapterLabel(items.first.filename);
        final last = chapterLabel(items.last.filename);
        return ChapterRun(
          range: items.length > 1 ? '${from + 1}–${from + items.length}' : '${from + 1}',
          name: items.length > 1 ? '$first → $last' : first,
          length: items.length,
          awayBefore: skipped >= _awayWorthSaying ? skipped : 0,
        );
      }(),
  ];
  return (runs: runs, total: chapters.length, appearing: stretches.fold(0, (sum, s) => sum + s.items.length));
}
