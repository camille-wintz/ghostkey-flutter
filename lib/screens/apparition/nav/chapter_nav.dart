import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/chapter_numbers.dart';
import '../../../core/chapter_search.dart';
import '../../../core/plan_markers.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../media/library.dart';
import '../../../media/series_notes.dart';
import '../../../server/dto/media.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../store/active_project.dart';
import '../../../ui/press.dart';
import '../../../ui/room_title_bar.dart';
import '../document_resolve.dart';
import '../room_alert.dart';
import 'chapter_nav_state.dart';
import 'chapter_tile.dart';
import 'document_menu.dart';
import 'nav_items.dart';
import 'folder_tile.dart';
import 'nav_extents.dart';
import 'note_tile.dart';
import 'open_chapter_card.dart';
import '../../../ui/hold_to_drag.dart';
import 'section_header.dart';
import 'start_writing.dart';

/// The page Apparition opens on (Cleo, 2026-09-24 — it used to be a panel
/// unfolded from the open chapter's title, which read as a menu over a
/// chapter rather than the room itself): the book in the bar with its count
/// under it, search (reaches notes too), plan dots, and the chapter you were
/// last in marked. ONE scroll view over the room's home and both sections,
/// every row a fixed extent — a hundred-chapter book mounts a screenful.
///
/// It opens at the top, on the home (2026-10-02): the list used to open
/// scrolled to the last chapter, and the home's where-you-left-off card is
/// that door now. A row opens its document as a page pushed on top
/// ([onOpen]); the bar's chevron is the way out of the room.
class ChapterNav extends ConsumerStatefulWidget {
  const ChapterNav({
    super.key,
    required this.state,
    required this.rename,
    required this.onBack,
    required this.onOpen,
    required this.onOpenSeriesNote,
    this.head,
  });
  final ChapterNavState state;
  final RecentRename rename;
  final VoidCallback onBack;

  /// Open a document (a chapter or a note), by filename, as its own page.
  final ValueChanged<String> onOpen;

  /// Open a series note — a library text every book of the series lists
  /// after its own notes — as its own page.
  final ValueChanged<MediaItem> onOpenSeriesNote;

  /// Drawn above the Chapters header while the list isn't searched — the
  /// room's home.
  final Widget? head;

  @override
  ConsumerState<ChapterNav> createState() => _ChapterNavState();
}

class _ChapterNavState extends ConsumerState<ChapterNav> {
  final ScrollController _scroll = ScrollController();
  late final TextEditingController _search = TextEditingController(text: widget.state.query);

  /// Where the last hold lifted a row from, per group; a drop back on the
  /// same slot is the row's menu rather than a move — but only when the finger
  /// stayed put. A drag that wanders off and comes back, or drops short of
  /// half a row, meant to move and must not pop the menu.
  int? _liftedChapter;
  int? _liftedNote;

  /// Where the finger went down, and the furthest it has been from there.
  Offset? _downAt;
  double _travel = 0;

  bool _heldInPlace(int dropped, int? lifted) => dropped == lifted && _travel < kTouchSlop;

  String get _projectId => widget.state.projectId;

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  NavLayout _layout(ProjectFull data) {
    final state = widget.state;
    final rows = filterChapterTree(state.chaptersOf(data), state.query, state.isCollapsed);
    final notes = state.notesOf(data).where((n) => matchesQuery(n.label, state.query)).toList();
    return layoutNav(rows, notes, state.query);
  }

  void _select(String filename) => widget.onOpen(filename);

  Future<void> _guard(Future<void> Function() action, String title) async {
    try {
      await action();
    } catch (e) {
      if (mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
    }
  }

  Future<void> _createChapter(ProjectFull data, {String? inFolder}) => _guard(() async {
    final filename = await widget.state.createChapter(data, inFolder: inFolder);
    if (mounted) _select(filename);
  }, 'Could not create chapter');

  Future<void> _createNote(ProjectFull data) => _guard(() async {
    final filename = await widget.state.createNote(data);
    if (mounted) _select(filename);
  }, 'Could not create note');

  Future<void> _rowMenu(ProjectFull data, DocumentSummary doc) =>
      showDocumentMenu(context, ref, state: widget.state, recent: widget.rename, data: data, doc: doc);

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(projectProvider(_projectId)).value;
    final words = ref.watch(projectWordCountProvider(_projectId)).value;
    final markers = planMarkers(ref.watch(projectPlanProvider(_projectId)).value);
    final active = ref.watch(activeProjectProvider.select((p) => p.activeChapter));
    final seriesNotes = seriesNotesOf(ref.watch(libraryProvider(_projectId)).value);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final project = data?.project;
        final title = project?.displayTitle ?? 'Project';
        final tree = data == null ? const <ChaptersListEntry>[] : state.chaptersOf(data);
        final inBook = chaptersInTree(tree);
        final chapterCount = inBook.length;
        final heads = chapterHeads(tree);
        final sizes = folderSizes(tree);
        final done = inBook.where((d) => markers[d.id]?.done ?? false).length;
        final layout = data == null ? layoutNav(const [], const [], state.query) : _layout(data);
        final shownSeries = [
          for (final item in seriesNotes)
            if (matchesQuery(_seriesLabel(item), state.query)) item,
        ];
        // A search shows matches out of their places, so there is nowhere to drop.
        final searching = state.query.isNotEmpty;
        final canReorder = !searching && !state.pending;
        // A book with no chapters: the whole list — the home, the Chapters
        // header — gives way to the one thing to do, the desk's big "Write
        // the first chapter" door (Cleo, 2026-10-08). Notes stay if the book
        // has any — they are the author's, not furniture.
        final bare = data != null && chapterCount == 0 && state.query.isEmpty;

        return ColoredBox(
          color: Ds.void_,
          child: Column(
            children: [
              RoomTitleBar(
                title: title,
                onBack: widget.onBack,
                subtitle: data == null
                    ? null
                    : Text(
                        '$chapterCount ${chapterCount == 1 ? 'chapter' : 'chapters'}'
                        '${words != null ? ' · ${formatWords(words)} words' : ''}',
                      ),
              ),
              _SearchRow(controller: _search, query: state.query, onChanged: state.setQuery),
              Expanded(
                child: Listener(
                  onPointerDown: (e) {
                    _downAt = e.position;
                    _travel = 0;
                  },
                  onPointerMove: (e) {
                    final from = _downAt;
                    if (from != null) _travel = max(_travel, (e.position - from).distance);
                  },
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      if (widget.head case final head? when state.query.isEmpty && !bare)
                        SliverToBoxAdapter(child: head),
                      if (bare) SliverToBoxAdapter(child: StartWriting(onStart: () => _createChapter(data))),
                      // Each section is its own group, so its header stays pinned
                      // while its rows scroll under it and the next header takes
                      // its place — the + stays a thumb away.
                      if (!bare)
                        SliverMainAxisGroup(
                          slivers: [
                            PinnedHeaderSliver(
                              child: SectionHeader(
                                label: 'Chapters',
                                reading: done > 0 && !searching ? '$done of $chapterCount done' : null,
                                onAdd: data == null ? null : () => _createChapter(data),
                              ),
                            ),
                            if (layout.chaptersMessage != null)
                              SliverToBoxAdapter(child: _Message(layout.chaptersMessage!))
                            else
                              SliverReorderableList(
                                itemCount: layout.chapterRows.length,
                                itemExtentBuilder: (i, _) => i >= layout.chapterRows.length
                                    ? null
                                    : switch (layout.chapterRows[i]) {
                                        FolderRow() => folderRowHeight,
                                        ChapterRow(:final doc) =>
                                          doc.filename == active ? openChapterHeight : chapterRowHeight,
                                      },
                                proxyDecorator: _carried,
                                onReorderStart: (i) => _lift(() => _liftedChapter = i),
                                onReorderEnd: (i) {
                                  if (!_heldInPlace(i, _liftedChapter) || data == null) return;
                                  final row = layout.chapterRows[i];
                                  if (row is ChapterRow) _rowMenu(data, row.doc);
                                },
                                onReorderItem: (from, to) {
                                  if (data == null) return;
                                  _guard(
                                    () => state.moveChapter(data, layout.chapterRows, from, to),
                                    'Could not move chapter',
                                  );
                                },
                                itemBuilder: (context, i) {
                                  final row = layout.chapterRows[i];
                                  return switch (row) {
                                    FolderRow(:final id, :final name) => FolderTile(
                                      key: ValueKey('g-$id'),
                                      name: name,
                                      size: sizes[id] ?? 0,
                                      open: !state.isCollapsed(id),
                                      onToggle: () => state.toggleFolder(id),
                                      onAdd: data == null ? null : () => _createChapter(data, inFolder: id),
                                    ),
                                    ChapterRow(:final doc, :final nested) => HoldToDrag(
                                      key: ValueKey('c-${doc.id}'),
                                      index: i,
                                      enabled: canReorder,
                                      child: doc.filename == active
                                          ? OpenChapterCard(
                                              label: heads[doc.id]?.title ?? doc.label,
                                              number: heads[doc.id]?.number,
                                              words: doc.wordCount,
                                              updatedAt: doc.updatedAt,
                                              nested: nested,
                                              marker: markers[doc.id],
                                              onTap: () => _select(doc.filename),
                                              onLongPress: !searching || data == null
                                                  ? null
                                                  : () => _rowMenu(data, doc),
                                            )
                                          : ChapterTile(
                                              label: heads[doc.id]?.title ?? doc.label,
                                              number: heads[doc.id]?.number,
                                              words: doc.wordCount,
                                              nested: nested,
                                              marker: markers[doc.id],
                                              onTap: () => _select(doc.filename),
                                              onLongPress: !searching || data == null
                                                  ? null
                                                  : () => _rowMenu(data, doc),
                                            ),
                                    ),
                                  };
                                },
                              ),
                          ],
                        ),
                      if ((layout.showNotes || shownSeries.isNotEmpty) &&
                          (!bare || layout.notes.isNotEmpty || shownSeries.isNotEmpty)) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: navGapHeight)),
                        SliverMainAxisGroup(
                          slivers: [
                            PinnedHeaderSliver(
                              child: SectionHeader(
                                label: 'Notes',
                                onAdd: data == null || state.query.isNotEmpty ? null : () => _createNote(data),
                              ),
                            ),
                            SliverReorderableList(
                              itemCount: layout.notes.length,
                              itemExtent: noteRowHeight,
                              proxyDecorator: _carried,
                              onReorderStart: (i) => _lift(() => _liftedNote = i),
                              onReorderEnd: (i) {
                                if (!_heldInPlace(i, _liftedNote) || data == null) return;
                                _rowMenu(data, layout.notes[i]);
                              },
                              onReorderItem: (from, to) {
                                if (data == null) return;
                                _guard(() => state.moveNote(data, from, to), 'Could not move note');
                              },
                              itemBuilder: (context, i) {
                                final doc = layout.notes[i];
                                return HoldToDrag(
                                  key: ValueKey('n-${doc.id}'),
                                  index: i,
                                  enabled: canReorder,
                                  child: NoteTile(
                                    label: doc.label,
                                    active: doc.filename == active,
                                    onTap: () => _select(doc.filename),
                                    onLongPress: !searching || data == null ? null : () => _rowMenu(data, doc),
                                  ),
                                );
                              },
                            ),
                            // After the book's own notes, and not draggable: the
                            // book's note order holds only its own.
                            SliverFixedExtentList.builder(
                              itemExtent: noteRowHeight,
                              itemCount: shownSeries.length,
                              itemBuilder: (context, i) {
                                final item = shownSeries[i];
                                return NoteTile(
                                  key: ValueKey('s-${item.id}'),
                                  label: _seriesLabel(item),
                                  series: true,
                                  active: false,
                                  onTap: () => widget.onOpenSeriesNote(item),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                      // The page runs under the gesture bar; the last row clears it.
                      SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 24)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _lift(void Function() remember) {
    remember();
    unawaited(HapticFeedback.selectionClick());
  }

  /// The carried row: the row it lifted, raised a surface step.
  ///
  /// Front-loaded against Flutter's 250ms proxy animation, which is what
  /// drives this: eased out, the raise has arrived in about 80ms, so the row
  /// looks picked up when the hold ends rather than a quarter second later —
  /// and lets go as promptly on the drop. No shadow and no edge: the house
  /// parts surfaces by a step, and the list draws no lines.
  static Widget _carried(Widget child, int index, Animation<double> animation) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final lift = Curves.easeOutQuart.transform(animation.value);
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(Ds.void_, Ds.raise, lift),
          borderRadius: BorderRadius.circular(DsGeom.radius * lift),
        ),
        child: child,
      );
    },
  );
}

String _seriesLabel(MediaItem item) => item.title.trim().isEmpty ? 'Untitled' : item.title;

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.controller, required this.query, required this.onChanged});
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;

  @override
  // The house field: a surf well with its rim, the one line on this page —
  // a control has to read as one.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
    child: Container(
      height: DsGeom.ctl + 6,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Ds.surf,
        borderRadius: BorderRadius.circular(DsGeom.radius),
        border: Border.all(color: Ds.edgeHi),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: 15, color: Ds.faint),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              textInputAction: TextInputAction.search,
              cursorColor: Ds.accent,
              style: DsStyle.ui(DsText.body, color: Ds.hi),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: 'Search chapters and notes',
                hintStyle: DsStyle.ui(DsText.body, color: Ds.low),
              ),
            ),
          ),
          if (query.isNotEmpty)
            Press(
              onPressed: () {
                controller.clear();
                onChanged('');
              },
              semanticLabel: 'Clear search',
              hitSlop: 10,
              builder: (context, pressed) => Icon(LucideIcons.x, size: 15, color: Ds.mid),
            ),
        ],
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: navMessageHeight,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: DsStyle.ui(DsText.body, color: Ds.low),
      ),
    ),
  );
}
