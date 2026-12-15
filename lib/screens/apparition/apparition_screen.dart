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
import '../media/series_note_screen.dart';
import '../project/project_root.dart';
import '../../search/book_search.dart';
import '../project/room_entering.dart';
import 'chapter_screen.dart';
import 'document_resolve.dart';
import 'nav/chapter_nav.dart';
import 'nav/chapter_nav_state.dart';
import 'search/search_tab.dart';
import 'tabs/apparition_tab.dart';
import 'tabs/apparition_tab_bar.dart';
import 'tabs/streaks_tab.dart';

/// The writing room: three pages under a bottom bar (Cleo, 2026-12-07) —
/// Streaks (where you left off, the words, the latest cat: `ApparitionHome`),
/// Chapters (the book's chapters and notes) and Search (the whole book, by
/// its words or by meaning) — and each document opening as a page pushed on
/// top. Until then the home sat above the chapter list as one page. `activeChapter`
/// belongs here and nowhere else: it is the document that is open, or was last
/// open, which the list marks and scrolls to.
///
/// The room is built AFTER the push lands, not during it (`Entered`).
///
/// What the pages remember while the room is up (the list's query, its folded
/// folders, an order that has not landed; the search and its answer; which
/// page is showing) lives here, so a chapter opened and closed comes back to
/// the page as it was left.
class ApparitionScreen extends ConsumerStatefulWidget {
  const ApparitionScreen({super.key, this.open});
  static const route = '/apparition';

  /// A document to open straight away, by filename — for a door elsewhere that
  /// leads into one chapter (Mara's "Open chapter one"). Back from it is the
  /// list, as it is for a chapter opened from there.
  final String? open;

  @override
  ConsumerState<ApparitionScreen> createState() => _ApparitionScreenState();
}

class _ApparitionScreenState extends ConsumerState<ApparitionScreen> {
  ChapterNavState? _nav;
  BookSearch? _search;
  final RecentRename _rename = RecentRename();
  ApparitionTab _tab = ApparitionTab.streaks;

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
        final now = names[chaptersInTree(before).where((d) => d.filename == active).firstOrNull?.id];
        if (now != null && now != active) ref.read(activeProjectProvider.notifier).setActiveChapter(now);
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

  /// A series note: read-only here, editing stays on the desk.
  void _openSeriesNote(MediaItem item) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SeriesNoteScreen(projectId: ProjectScope.of(context), itemId: item.id, title: item.title),
    ),
  );

  @override
  Widget build(BuildContext context) => Entered(
    room: roomFor(RoomKey.apparition),
    builder: (context) {
      void back() => Navigator.of(context).pop();
      return Scaffold(
        backgroundColor: Ds.void_,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab.index,
            children: [
              StreaksTab(onBack: back, onOpen: _open),
              ChapterNav(state: _nav!, rename: _rename, onBack: back, onOpen: _open, onOpenSeriesNote: _openSeriesNote),
              SearchTab(
                search: _search!,
                onBack: back,
                onOpen: (filename, at) => _open(filename, landAt: at),
              ),
            ],
          ),
        ),
        bottomNavigationBar: ApparitionTabBar(
          current: _tab,
          onSelect: (tab) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _tab = tab);
          },
        ),
      );
    },
  );
}
