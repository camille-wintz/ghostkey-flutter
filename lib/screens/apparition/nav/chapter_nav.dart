import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chapter_search.dart';
import '../../../core/plan_markers.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../store/active_project.dart';
import '../document_resolve.dart';
import '../room_alert.dart';
import 'additions.dart';
import 'chapter_nav_state.dart';
import 'chapter_rows.dart';
import 'document_menu.dart';
import 'nav_bar.dart';
import 'nav_extents.dart';
import 'nav_message.dart';
import 'plan_keys.dart';
import 'start_writing.dart';

/// The Chapters page: the book in the bar with its count under it and a
/// search by title, the plan's dots with what they mean — each a filter —
/// then the chapters. What the book can be given is the dock's plus.
///
/// Folders open in place (Cleo's canvas, 2026-12-30; for a day before it each
/// was a page of its own), and a folder's heading stays at the top while its
/// chapters scroll under it. Every row is a fixed extent, so the page opens on
/// the chapter you were last in, with what comes before it still in view. A
/// row opens its document as a page pushed on top ([onOpen]).
class ChapterNav extends ConsumerStatefulWidget {
  const ChapterNav({
    super.key,
    required this.state,
    required this.rename,
    required this.shown,
    required this.onBack,
    required this.onOpen,
  });
  final ChapterNavState state;
  final RecentRename rename;

  /// The room is on this page. It is kept built while another shows, and each
  /// time it is come back to it starts over: no search, no filter, landed on
  /// the open chapter.
  final bool shown;
  final VoidCallback onBack;

  /// Open a chapter, by filename, as its own page.
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<ChapterNav> createState() => _ChapterNavState();
}

class _ChapterNavState extends ConsumerState<ChapterNav> {
  final ScrollController _scroll = ScrollController();
  late final NavSearch _search = NavSearch()..addListener(_searched);
  PlanTally? _only;
  String _query = '';

  /// The rows as last built, for the scroll that follows a build.
  NavRows _nav = NavRows(const [], active: null);

  /// Still to land on the open chapter: the book may not have been read yet.
  bool _landing = false;

  /// The folder to land on instead: one just made.
  String? _landingFolder;

  String get _projectId => widget.state.projectId;

  @override
  void initState() {
    super.initState();
    _landing = widget.shown;
    widget.state.addListener(_showNewFolder);
  }

  @override
  void didUpdateWidget(ChapterNav old) {
    super.didUpdateWidget(old);
    if (widget.shown == old.shown) return;
    _only = null;
    // Its listeners rebuild, which a build in progress won't have.
    if (_search.open) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _search.close() : null);
    _landing = widget.shown;
  }

  @override
  void dispose() {
    widget.state.removeListener(_showNewFolder);
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _searched() {
    setState(() {});
    if (_search.query == _query) return;
    _query = _search.query;
    _query.isEmpty ? _landing = true : _toTop();
  }

  /// A folder just made is shown whatever the list was narrowed to.
  void _showNewFolder() {
    final id = widget.state.takeNewFolder();
    if (id == null) return;
    if (_search.open) _search.close();
    setState(() {
      _only = null;
      _landingFolder = id;
      _landing = true;
    });
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _filter(PlanTally tally) {
    final off = _only?.marker.kind == tally.marker.kind && _only != null;
    setState(() {
      _only = off ? null : tally;
      _landing = off;
    });
    if (!off) _toTop();
  }

  /// Scrolls the row that [test] finds to a little above the middle of the
  /// viewport, which runs under the dock: the middle of what shows.
  void _land(bool Function(ChapterListRow row) test) {
    if (!_scroll.hasClients) return;
    final at = _nav.rows.indexWhere(test);
    final position = _scroll.position;
    final target = at < 0 ? 0.0 : _nav.offsets[at] - position.viewportDimension * 0.44;
    _scroll.jumpTo(min(max(0, target), position.maxScrollExtent));
  }

  void _landWhenBuilt() {
    if (!_landing) return;
    _landing = false;
    final folder = _landingFolder;
    _landingFolder = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _land(
        (row) => folder == null
            ? row is ChapterRow && row.doc.filename == _nav.active
            : row is FolderRow && row.id == folder,
      );
    });
  }

  Future<void> _guard(Future<void> Function() action, String title) async {
    try {
      await action();
    } catch (e) {
      if (mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
    }
  }

  Future<void> _createChapter(ProjectFull data, {String? inFolder}) =>
      addChapter(context, state: widget.state, data: data, inFolder: inFolder, onOpen: widget.onOpen);

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(projectProvider(_projectId)).value;
    final words = ref.watch(projectWordCountProvider(_projectId)).value;
    final markers = planMarkers(ref.watch(projectPlanProvider(_projectId)).value);
    final active = ref.watch(activeProjectProvider.select((p) => p.activeChapter));

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final tree = data == null ? const <ChaptersListEntry>[] : state.chaptersOf(data);
        final inBook = chaptersInTree(tree);
        final tallies = planTallies(markers, inBook);
        // The last chapter that owed it may have been settled since.
        final only = _only == null ? null : tallies.where((t) => t.marker.kind == _only!.marker.kind).firstOrNull;
        final narrowed = only != null || _search.query.isNotEmpty;
        _nav = NavRows(
          filterChapterTree(
            tree,
            _search.query,
            state.isCollapsed,
            only: only == null
                ? null
                : (doc) => markers.containsKey(doc.id) && markers[doc.id]!.kind == only.marker.kind,
          ),
          active: active,
        );
        // A book with nothing in it: the page gives way to the one thing to
        // do, the desk's big "Write the first chapter" door (Cleo, 2026-10-08).
        final bare = data != null && tree.isEmpty;
        if (data != null) _landWhenBuilt();

        return ColoredBox(
          color: Ds.void_,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NavBar(
                title: data?.project.displayTitle ?? 'Project',
                reading: data == null
                    ? null
                    : [plural(inBook.length, 'chapter'), if (words != null) '${formatWords(words)} words'].join(' · '),
                findLabel: 'Find a chapter by its title',
                search: _search,
                onBack: widget.onBack,
              ),
              if (tallies.isNotEmpty)
                PlanKeys(tallies: tallies, current: only, onToggle: _filter)
              else
                const SizedBox(height: 8),
              Expanded(
                child: data == null
                    ? const SizedBox.shrink()
                    : bare
                    ? SingleChildScrollView(child: StartWriting(onStart: () => _createChapter(data)))
                    : _nav.rows.isEmpty
                    ? const NavMessage('No chapter by that name.')
                    : _list(data, tree, markers, narrowed),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _list(ProjectFull data, List<ChaptersListEntry> tree, Map<String, PlanMarker> markers, bool narrowed) {
    final state = widget.state;
    final nav = _nav;
    final model = ChapterRowsModel(
      nav: nav,
      tree: tree,
      markers: markers,
      narrowed: narrowed,
      pending: state.pending,
      isCollapsed: state.isCollapsed,
      onOpen: (doc) => widget.onOpen(doc.filename),
      onMenu: (doc) =>
          unawaited(showDocumentMenu(context, ref, state: state, recent: widget.rename, data: data, doc: doc)),
      onMove: (from, to) =>
          unawaited(_guard(() => state.moveChapter(data, nav.rows, from, to), 'Could not move chapter')),
      onToggleFolder: state.toggleFolder,
      onFolderMenu: (folder) =>
          unawaited(showFolderMenu(context, state: state, data: data, folderId: folder.id, name: folder.name)),
      onAddTo: (folderId) => unawaited(_createChapter(data, inFolder: folderId)),
    );
    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          slivers: [
            ChapterRows(model: model),
            SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
        // The heading of the folder being scrolled through, at the top until
        // the folder's end pushes it off.
        Positioned(
          left: navMargin,
          right: navMargin,
          top: 0,
          child: ListenableBuilder(
            listenable: _scroll,
            builder: (context, _) {
              final pinned = _scroll.hasClients ? nav.pinnedAt(_scroll.offset) : null;
              if (pinned == null) return const SizedBox.shrink();
              return ClipRect(
                child: Transform.translate(
                  offset: Offset(0, -pinned.push),
                  child: model.folderTile(nav.rows[pinned.index] as FolderRow),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
