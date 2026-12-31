import '../../../ui/dock/dock_mark.dart';

/// The writing room's four pages, in the dock's order: the words and where
/// you left off, the book's chapters, its notes, the whole book searched.
enum ApparitionTab {
  streaks('Streaks', DockMark.flame),
  chapters('Chapters', DockMark.list),
  notes('Notes', DockMark.note),
  search('Search', DockMark.search);

  const ApparitionTab(this.label, this.mark);
  final String label;
  final DockMark mark;
}
