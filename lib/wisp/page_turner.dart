import '../server/dto/wisp.dart';

/// Where the author is in a book with an editor's notes on its pages, and the
/// steps from there: a page at a time, or a note at a time, which opens the
/// page it is on. Turning to a page picks its first note. The desk's
/// `margin/hooks/usePageTurner.ts` walks the same way.
class PageTurner {
  const PageTurner._(this.book, this.page, this.active);

  factory PageTurner.open(MarginBook book) => PageTurner._(book, 0, _firstOn(book, 0));

  final MarginBook book;

  /// The page open, zero-based.
  final int page;

  /// The note picked, its place in the whole list; null when the page has none.
  final int? active;

  MarginNote? get note => active == null ? null : book.notes[active!];

  static int? _firstOn(MarginBook book, int page) {
    final at = book.notes.indexWhere((n) => n.page == page);
    return at < 0 ? null : at;
  }

  PageTurner toPage(int page) => PageTurner._(book, page, _firstOn(book, page));
  PageTurner toNote(int index) => PageTurner._(book, book.notes[index].page, index);

  int? get prevPage => page > 0 ? page - 1 : null;
  int? get nextPage => page < book.pages.length - 1 ? page + 1 : null;

  /// With no note picked, the last one before this page.
  int? get prevNote {
    final at = active != null ? active! - 1 : book.notes.lastIndexWhere((n) => n.page < page);
    return at < 0 ? null : at;
  }

  /// With no note picked, the first one from this page on.
  int? get nextNote {
    final at = active != null ? active! + 1 : book.notes.indexWhere((n) => n.page >= page);
    return at < 0 || at >= book.notes.length ? null : at;
  }
}
