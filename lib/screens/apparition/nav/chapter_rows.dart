import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/chapter_numbers.dart';
import '../../../core/chapter_search.dart';
import '../../../core/plan_markers.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import 'document_row.dart';
import 'folder_end_tile.dart';
import 'folder_tile.dart';
import 'hold_list.dart';
import 'nav_extents.dart';

/// Everything a chapter list row needs to draw itself and answer a press.
class ChapterRowsModel {
  ChapterRowsModel({
    required this.nav,
    required this.tree,
    required this.markers,
    required this.narrowed,
    required this.pending,
    required this.isCollapsed,
    required this.onOpen,
    required this.onMenu,
    required this.onMove,
    required this.onToggleFolder,
    required this.onFolderMenu,
    required this.onAddTo,
  });

  final NavRows nav;

  /// The whole book, for the numbers and what each folder holds.
  final List<ChaptersListEntry> tree;
  final Map<String, PlanMarker> markers;

  /// Rows are only those that match: nothing lifts or folds, and a hold is
  /// the menu.
  final bool narrowed;

  /// A move is still saving: nothing lifts.
  final bool pending;
  final bool Function(String folderId) isCollapsed;
  final ValueChanged<DocumentSummary> onOpen;
  final ValueChanged<DocumentSummary> onMenu;
  final void Function(int from, int to) onMove;
  final ValueChanged<String> onToggleFolder;
  final ValueChanged<FolderRow> onFolderMenu;

  /// A new chapter in the folder with this id.
  final ValueChanged<String> onAddTo;

  late final Map<String, ChapterHead> heads = chapterHeads(tree);
  late final Map<String, ChapterGroup> folders = {for (final g in tree.whereType<ChapterGroup>()) g.id: g};

  Widget folderTile(FolderRow row) {
    final chapters = folders[row.id]?.chapters ?? const <DocumentSummary>[];
    final total = plural(chapters.length, 'chapter');
    final String reading;
    if (chapters.isEmpty) {
      reading = 'No chapters yet';
    } else if (narrowed) {
      final ids = {for (final d in chapters) d.id};
      final shown = nav.rows.whereType<ChapterRow>().where((r) => ids.contains(r.doc.id)).length;
      reading = '$shown of $total';
    } else {
      reading = '$total · ${formatWords(chapters.fold(0, (sum, d) => sum + (d.wordCount ?? 0)))} words';
    }
    return FolderTile(
      icon: LucideIcons.folder,
      name: row.name,
      reading: reading,
      open: narrowed || !isCollapsed(row.id),
      lit: chapters.any((d) => d.filename == nav.active),
      onToggle: narrowed ? null : () => onToggleFolder(row.id),
      onLongPress: pending ? null : () => onFolderMenu(row),
    );
  }

  Widget chapterTile(DocumentSummary doc) {
    final head = heads[doc.id];
    final number = head?.number;
    // Only its number says which it is, so a page without one keeps its name.
    final untitled = number != null && isUntitledChapter(doc.label);
    final words = doc.wordCount ?? 0;
    return DocumentRow(
      title: untitled ? 'No title yet' : head?.title ?? doc.label,
      untitled: untitled,
      lead: number == null ? null : numberLead(number),
      semanticLead: number == null ? null : 'Chapter $number',
      length: words > 0 ? formatWords(words) : 'Not started',
      updatedAt: doc.updatedAt,
      marker: markers[doc.id],
      active: doc.filename == nav.active,
      hint: narrowed ? 'Hold for options' : 'Hold for options, or hold and drag to move',
      onTap: () => onOpen(doc),
      onLongPress: narrowed ? () => onMenu(doc) : null,
    );
  }
}

/// The book's chapters as a sliver: loose ones on the page, each folder a
/// panel with its heading, its chapters and its foot. The panel is drawn a
/// row at a time, so a row lifted out of one takes its own strip with it.
class ChapterRows extends StatelessWidget {
  const ChapterRows({super.key, required this.model});
  final ChapterRowsModel model;

  @override
  Widget build(BuildContext context) {
    final nav = model.nav;
    final rows = nav.rows;
    return HoldList(
      itemCount: rows.length,
      enabled: !model.narrowed && !model.pending,
      canLift: (i) => rows[i] is ChapterRow,
      extentOf: nav.extentOf,
      onHold: (i) {
        if (rows[i] case ChapterRow(:final doc)) model.onMenu(doc);
      },
      onMove: model.onMove,
      itemBuilder: (context, i) => switch (rows[i]) {
        final FolderRow folder => _slot(i, ValueKey('g-${folder.id}'), true, model.folderTile(folder)),
        ChapterRow(:final doc, :final nested) => _slot(i, ValueKey('c-${doc.id}'), nested, model.chapterTile(doc)),
        FolderEndRow(:final id, :final name) => _slot(
          i,
          ValueKey('e-$id'),
          true,
          FolderEndTile(folder: name, onAdd: () => model.onAddTo(id)),
        ),
      },
    );
  }

  Widget _slot(int i, Key key, bool inFolder, Widget child) {
    final heading = model.nav.rows[i] is FolderRow;
    const corner = Radius.circular(DsGeom.radius);
    return Padding(
      key: key,
      padding: EdgeInsets.fromLTRB(navMargin, model.nav.gapBefore(i), navMargin, model.nav.gapAfter(i)),
      child: inFolder
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: Ds.panel,
                borderRadius: BorderRadius.vertical(
                  top: heading ? corner : Radius.zero,
                  bottom: model.nav.endsFolder(i) ? corner : Radius.zero,
                ),
              ),
              child: child,
            )
          : child,
    );
  }
}
