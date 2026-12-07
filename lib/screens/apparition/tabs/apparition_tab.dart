import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The writing room's three pages, in the bottom bar's order: the words and
/// where you left off, the book's chapters, the whole book searched.
enum ApparitionTab {
  streaks('Streaks', LucideIcons.flame),
  chapters('Chapters', LucideIcons.listOrdered),
  search('Search', LucideIcons.search);

  const ApparitionTab(this.label, this.icon);
  final String label;
  final IconData icon;
}
