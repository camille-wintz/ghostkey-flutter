import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/text_search.dart';
import '../../ds/tokens.dart';
import '../../editor/capture_launchers.dart';
import '../../rewards/providers.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/media.dart';
import '../../server/dto/projects.dart';
import '../../server/providers.dart';
import '../../store/active_project.dart';
import '../../ui/dock/dock_fade.dart';
import '../media/series_note_screen.dart';
import '../project/project_root.dart';
import '../../search/book_search.dart';
import '../project/room_entering.dart';
import 'chapter_screen.dart';
import 'document_resolve.dart';
import 'nav/additions.dart';
import 'nav/chapter_nav.dart';
import 'nav/chapter_nav_state.dart';
import 'nav/notes_nav.dart';
import 'search/search_tab.dart';
import 'tabs/add_to_book_menu.dart';
import 'tabs/apparition_tab.dart';
import 'tabs/apparition_tab_bar.dart';
import 'tabs/streaks_tab.dart';

/// The writing room: four pages over a dock (Cleo, 2026-12-07; Notes
/// out of Chapters on 2026-12-30) — Streaks (the book's home, the desk's
/// landing: `ApparitionHome`, and its history), Chapters, Notes and Search
/// (the whole book, by its words or by meaning) — and each document opening as
/// a page pushed on top. The dock's plus adds a chapter, a folder or a note
/// from any of them. Until then the home sat above the chapter list as one page. `activeChapter`
/// belongs here and nowhere else: it is the document that is open, or was last
/// open, which the list marks and scrolls to.
///
/// The room is built AFTER the push lands, not during it (`Entered`).
///
/// What the pages remember while the room is up (the folded folders, an
/// order that has not landed; the search and its answer; which
/// page is showing) lives here, so a chapter opened and closed comes back to
/// the page as it was left.
class ApparitionScreen extends ConsumerStatefulWidget {
  const ApparitionScreen({super.key, this.open, this.tab = ApparitionTab.streaks});
  static const route = '/apparition';

  /// A document to open straight away, by filename — for a door elsewhere that
  /// leads into one chapter (Mara's "Open chapter one"). Back from it is the
  /// list, as it is for a chapter opened from there.
  final String? open;

  /// The page the room opens on.
  final ApparitionTab tab;

  @override
  ConsumerState<ApparitionScreen> createState() => _ApparitionScreenState();
}

class _ApparitionScreenState extends ConsumerState<ApparitionScreen> {
  ChapterNavState? _nav;
  BookSearch? _search;
  final RecentRename _rename = RecentRename();
  late ApparitionTab _tab = widget.tab;

  /// The plus's menu is up.
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    final open = widget.open;
    if (open != null) WidgetsBinding.instance.addPostFrameCallback((_) => _open(open));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final projectId = ProjectScope.of(context);
    _search ??= BookSearch(projectId: projectId);
    _nav ??= ChapterNavState(
      projectId: projectId,
      refreshProject: () => ref.invalidate(projectProvider(projectId)),
      // The open chapter is held by its name, and a move can change that name.
      onChaptersNamed: (before, names) {
        final active = ref.read(activeProjectProvider).activeChapter;
        final id = chaptersInTree(before).where((d) => d.filename == active).firstOrNull?.id;
        final now = names[id];
        if (id == null || now == null || now == active) return;
        _rename.note(id, now);
        ref.read(activeProjectProvider.notifier).setActiveChapter(now);
      },
    );
  }

  @override
  void dispose() {
    _nav?.dispose();
    _search?.dispose();
    super.dispose();
  }

  Future<void> _open(String filename, {PassageTarget? landAt}) async {
    if (!mounted) return;
    _rename.forget();
    ref.read(activeProjectProvider.notifier).setActiveChapter(filename);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChapterScreen(
          nav: _nav!,
          rename: _rename,
          landAt: landAt,
          onDictate: CaptureLaunchers.dictate,
          onScan: CaptureLaunchers.scan,
        ),
      ),
    );
    // The home stood under the chapter the whole time: what was written
    // there is the words, the streak, perhaps a cat, and where you left off.
    if (!mounted) return;
    ref.invalidate(rewardsProvider);
    ref.invalidate(catsProvider);
    ref.invalidate(projectProvider(ProjectScope.of(context)));
  }

  void _show(ApparitionTab tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tab = tab;
      _adding = false;
    });
  }

  void _setAdding(bool adding) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _adding = adding);
  }

  void _add(BookAddition addition) {
    final state = _nav!;
    final data = ref.read(projectProvider(state.projectId)).value;
    if (data == null) return;
    switch (addition) {
      case BookAddition.chapter:
        _show(ApparitionTab.chapters);
        unawaited(addChapter(context, state: state, data: data, onOpen: _open));
      case BookAddition.note:
        _show(ApparitionTab.notes);
        unawaited(addNote(context, state: state, data: data, onOpen: _open));
      case BookAddition.folder:
        _setAdding(false);
        unawaited(addFolder(context, state: state, data: data, onNamed: () => _show(ApparitionTab.chapters)));
    }
  }

  /// A series note: read-only here, editing stays on the desk.
  void _openSeriesNote(MediaItem item) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SeriesNoteScreen(projectId: ProjectScope.of(context), itemId: item.id, title: item.title),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(projectProvider(ProjectScope.of(context)).select((p) => p.hasValue));
    return Entered(
      room: roomFor(RoomKey.apparition),
      builder: (context) {
        void back() => Navigator.of(context).pop();
        return PopScope(
          canPop: !_adding,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && _adding) _setAdding(false);
          },
          child: Scaffold(
            backgroundColor: Ds.void_,
            extendBody: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                SafeArea(
                  bottom: false,
                  child: IndexedStack(
                    index: _tab.index,
                    children: [
                      // An IndexedStack keeps its hidden pages ticking; the home's moon
                      // and halo should not breathe behind the chapter list.
                      TickerMode(
                        enabled: _tab == ApparitionTab.streaks,
                        child: StreaksTab(state: _nav!, onBack: back, onOpen: _open),
                      ),
                      ChapterNav(
                        state: _nav!,
                        rename: _rename,
                        shown: _tab == ApparitionTab.chapters,
                        onBack: back,
                        onOpen: _open,
                      ),
                      NotesNav(
                        state: _nav!,
                        rename: _rename,
                        shown: _tab == ApparitionTab.notes,
                        onBack: back,
                        onOpen: _open,
                        onOpenSeriesNote: _openSeriesNote,
                      ),
                      SearchTab(
                        search: _search!,
                        onBack: back,
                        onOpen: (filename, at) => _open(filename, landAt: at),
                      ),
                    ],
                  ),
                ),
                const DockFade(),
                if (_adding) AddToBookMenu(onPick: _add, onClose: () => _setAdding(false)),
              ],
            ),
            bottomNavigationBar: ApparitionTabBar(
              current: _tab,
              onSelect: _show,
              adding: _adding,
              onAdd: loaded ? () => _setAdding(!_adding) : null,
            ),
          ),
        );
      },
    );
  }
}
