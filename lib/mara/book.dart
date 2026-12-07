import '../core/words.dart';
import '../server/dto/projects.dart';

// The book as the Chapters page lists it once nothing is proposed: the
// manuscript's own chapters, in order, under their parts, each with the plan
// row that carries what it is for. Titles, order and parts are Apparition's;
// the row is the plan's (`planBoardProvider`).

sealed class BookRow {
  const BookRow();
}

class BookPartRow extends BookRow {
  const BookPartRow(this.name);
  final String name;
}

class BookChapterRow extends BookRow {
  const BookChapterRow(this.doc, {required this.number, required this.row});
  final DocumentSummary doc;
  final int number;

  /// The plan row carrying its notes and target; null until the board's
  /// reconcile has minted one.
  final PlanChapter? row;
}

List<BookRow> bookRows(List<ChaptersListEntry> tree, ProjectPlan? plan) {
  final rows = <String, PlanChapter>{};
  for (final r in plan?.chapters ?? const <PlanChapter>[]) {
    if (r.documentId case final id?) rows[id] = r;
  }
  var number = 0;
  BookChapterRow chapter(DocumentSummary doc) => BookChapterRow(doc, number: ++number, row: rows[doc.id]);
  return [
    for (final entry in tree)
      ...switch (entry) {
        DocumentSummary() => [chapter(entry)],
        ChapterGroup() => [BookPartRow(entry.name), ...entry.chapters.map(chapter)],
      },
  ];
}

/// The book in one reading, for the figure over the list: its chapters, its
/// parts, and the words their targets add up to (0 when none has one).
typedef BookFigure = ({int chapters, int parts, int plannedWords});

BookFigure bookFigure(List<BookRow> rows) {
  var chapters = 0, parts = 0, planned = 0;
  for (final row in rows) {
    switch (row) {
      case BookPartRow():
        parts++;
      case BookChapterRow(:final row):
        chapters++;
        planned += row?.targetWords ?? 0;
    }
  }
  return (chapters: chapters, parts: parts, plannedWords: planned);
}

/// The soft words beside the figure's number: "chapters in 3 parts, 64,000
/// words planned".
String bookFigureLine(BookFigure f) => [
      [f.chapters == 1 ? 'chapter' : 'chapters', if (f.parts > 1) 'in ${f.parts} parts'].join(' '),
      if (f.plannedWords > 0) '${formatWords(f.plannedWords)} words planned',
    ].join(', ');
