import '../../../core/chapter_search.dart';

// The chapter and note lists' row heights. Each is fixed, so a reorderable
// list knows every slot without measuring, a hundred-chapter book mounts a
// screenful, and the list can open on any row by arithmetic.

/// A chapter or a note.
const double documentRowHeight = 44;

/// The one that is open, drawn as a card with air above and below.
const double openDocumentHeight = 80;

/// A folder's heading: its name over what it holds.
const double folderRowHeight = 60;

/// The foot of an open folder: a new chapter in it.
const double folderEndHeight = 48;

/// Between a folder's panel and whatever stands before or after it.
const double navGroupGap = 8;

/// The page's margin beside a panel, and a row's own inset inside it. A row
/// outside any folder keeps both, so every row starts on one edge.
const double navMargin = 8;
const double navRowInset = 12;

/// The column a chapter's number, a note's or a folder's mark takes. A page
/// that takes no number has no column.
const double navLeadWidth = 42;

/// The list's index of rows: how high each is, and which end its folder.
class NavRows {
  NavRows(this.rows, {required this.active});
  final List<ChapterListRow> rows;

  /// The open chapter's filename.
  final String? active;

  /// The last row of a folder's panel, which rounds its corners off.
  bool endsFolder(int i) => switch (rows[i]) {
    FolderEndRow() => true,
    FolderRow() => i + 1 == rows.length || !_inFolder(rows[i + 1]),
    ChapterRow(:final nested) => nested && (i + 1 == rows.length || !_inFolder(rows[i + 1])),
  };

  static bool _inFolder(ChapterListRow row) => switch (row) {
    ChapterRow(:final nested) => nested,
    FolderEndRow() => true,
    FolderRow() => false,
  };

  /// The gap drawn above a row, inside its slot.
  double gapBefore(int i) => i > 0 && rows[i] is FolderRow ? navGroupGap : 0;

  /// The gap drawn below a row, inside its slot.
  double gapAfter(int i) {
    if (!endsFolder(i) || i + 1 == rows.length) return 0;
    return rows[i + 1] is ChapterRow ? navGroupGap : 0;
  }

  double extentOf(int i) =>
      gapBefore(i) +
      gapAfter(i) +
      switch (rows[i]) {
        FolderRow() => folderRowHeight,
        FolderEndRow() => folderEndHeight,
        ChapterRow(:final doc) => doc.filename == active ? openDocumentHeight : documentRowHeight,
      };

  /// Where each row starts, and after them where the last one ends.
  late final List<double> offsets = () {
    final out = <double>[0];
    for (var i = 0; i < rows.length; i++) {
      out.add(out.last + extentOf(i));
    }
    return out;
  }();

  /// The folder whose heading has scrolled off while its rows are still in
  /// view at [scroll], and how far up the next group has pushed it.
  ({int index, double push})? pinnedAt(double scroll) {
    for (var i = rows.length - 1; i >= 0; i--) {
      if (rows[i] is! FolderRow || offsets[i] + gapBefore(i) >= scroll) continue;
      var end = i;
      while (!endsFolder(end)) {
        end++;
      }
      final left = offsets[end + 1] - gapAfter(end) - scroll;
      if (end == i || left <= 0) return null;
      return (index: i, push: left < folderRowHeight ? folderRowHeight - left : 0);
    }
    return null;
  }
}
