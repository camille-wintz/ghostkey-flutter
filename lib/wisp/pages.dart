import 'package:flutter/widgets.dart';

import '../ui/dock/dock_mark.dart';

/// A report's drawing, a file of `assets/wisp/emblems/`, and the light it gives
/// off while a run is going.
enum ReportEmblem {
  hole(Color(0xffb98cff)),
  wave(Color(0xff9fc2ff)),
  chain(Color(0xff5ee0c8)),
  pencil(Color(0xfff4b58a)),
  shelf(Color(0xfff0a6c0));

  const ReportEmblem(this.light);
  final Color light;
}

/// Wisp's tasks with a page of their own, in the desk's menu order. The
/// descriptions are the desk's page subtitles.
enum WispPage {
  lineEditing('Line editing', 'Craft notes on each chapter, to accept one at a time', ReportEmblem.pencil),
  theme('Theme', 'The themes the book carries, and how they develop', ReportEmblem.chain),
  pacing('Pacing', "The book's rhythm as a wave", ReportEmblem.wave),
  genre('Genre expectations', 'Which promises of its genres the book keeps', ReportEmblem.shelf),
  continuity('Find plot holes', 'Contradictions across the book, and arcs that drift', ReportEmblem.hole);

  const WispPage(this.label, this.description, this.emblem);
  final String label;
  final String description;
  final ReportEmblem emblem;
}

/// The room's dock, in its order: the chapter critique (where Wisp
/// opens), the book's reports, the reverse outline, the developmental edit.
enum WispTab {
  chapters('Chapters', DockMark.list),
  reports('Reports', DockMark.report),
  outline('Outline', DockMark.tree),
  devEdit('Dev edit', DockMark.book);

  const WispTab(this.label, this.mark);
  final String label;
  final DockMark mark;
}

/// The reports tab's list, in its order.
const List<WispPage> reportPages = [
  WispPage.lineEditing,
  WispPage.continuity,
  WispPage.pacing,
  WispPage.theme,
  WispPage.genre,
];
