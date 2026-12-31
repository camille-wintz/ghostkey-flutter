import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/chapter_search.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../media/library.dart';
import '../../../media/series_notes.dart';
import '../../../server/dto/media.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../store/active_project.dart';
import '../document_resolve.dart';
import '../room_alert.dart';
import 'chapter_nav_state.dart';
import 'document_menu.dart';
import 'document_row.dart';
import 'hold_list.dart';
import 'nav_bar.dart';
import 'nav_extents.dart';
import 'nav_message.dart';
import 'series_notes_panel.dart';

/// The Notes page: the chapters' page for the book's notes, then the series'
/// in a panel of their own. The series' stay where the library has them: the
/// book's note order holds only its own.
class NotesNav extends ConsumerStatefulWidget {
  const NotesNav({
    super.key,
    required this.state,
    required this.rename,
    required this.shown,
    required this.onBack,
    required this.onOpen,
    required this.onOpenSeriesNote,
  });
  final ChapterNavState state;
  final RecentRename rename;

  /// The room is on this page; its search is gone once it isn't.
  final bool shown;
  final VoidCallback onBack;

  /// Open a note, by filename, as its own page.
  final ValueChanged<String> onOpen;

  /// Open a series note — a library text every book of the series lists —
  /// as its own page.
  final ValueChanged<MediaItem> onOpenSeriesNote;

  @override
  ConsumerState<NotesNav> createState() => _NotesNavState();
}

class _NotesNavState extends ConsumerState<NotesNav> {
  late final NavSearch _search = NavSearch()..addListener(() => setState(() {}));

  @override
  void didUpdateWidget(NotesNav old) {
    super.didUpdateWidget(old);
    if (widget.shown == old.shown || !_search.open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _search.close() : null);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() action, String title) async {
    try {
      await action();
    } catch (e) {
      if (mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
    }
  }

  void _menu(ProjectFull data, DocumentSummary doc) =>
      unawaited(showDocumentMenu(context, ref, state: widget.state, recent: widget.rename, data: data, doc: doc));

  @override
  Widget build(BuildContext context) {
    final projectId = widget.state.projectId;
    final data = ref.watch(projectProvider(projectId)).value;
    final active = ref.watch(activeProjectProvider.select((p) => p.activeChapter));
    final shared = seriesNotesOf(ref.watch(libraryProvider(projectId)).value);
    final series = shared.isEmpty ? null : ref.watch(seriesByIdProvider).value?[data?.project.seriesId];

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final query = _search.query;
        final all = data == null ? const <DocumentSummary>[] : state.notesOf(data);
        final notes = all.where((n) => matchesQuery(n.label, query)).toList();
        final fromSeries = shared.where((item) => matchesQuery(seriesNoteTitle(item), query)).toList();

        return ColoredBox(
          color: Ds.void_,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NavBar(
                title: data?.project.displayTitle ?? 'Project',
                reading: data == null ? null : plural(all.length + shared.length, 'note'),
                findLabel: 'Find a note by its title',
                search: _search,
                onBack: widget.onBack,
              ),
              Expanded(
                child: data == null
                    ? const SizedBox.shrink()
                    : notes.isEmpty && fromSeries.isEmpty
                    ? NavMessage(query.isEmpty ? 'No notes yet.' : 'No note by that name.')
                    : CustomScrollView(
                        slivers: [
                          const SliverToBoxAdapter(child: SizedBox(height: 8)),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: navMargin),
                            sliver: _own(data, notes, active, query.isNotEmpty),
                          ),
                          if (fromSeries.isNotEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(navMargin, notes.isEmpty ? 0 : navGroupGap, navMargin, 0),
                                child: SeriesNotesPanel(
                                  name: series == null || series.implicit ? 'Series notes' : series.name,
                                  items: fromSeries,
                                  forceOpen: query.isNotEmpty,
                                  onOpen: widget.onOpenSeriesNote,
                                ),
                              ),
                            ),
                          SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _own(ProjectFull data, List<DocumentSummary> notes, String? active, bool searching) => HoldList(
    itemCount: notes.length,
    extentOf: (i) => notes[i].filename == active ? openDocumentHeight : documentRowHeight,
    // A search shows matches out of their places, so there is nowhere to drop.
    enabled: !searching && !widget.state.pending,
    onHold: (i) => _menu(data, notes[i]),
    onMove: (from, to) => unawaited(_guard(() => widget.state.moveNote(data, from, to), 'Could not move note')),
    itemBuilder: (context, i) {
      final doc = notes[i];
      final words = doc.wordCount ?? 0;
      return DocumentRow(
        key: ValueKey('n-${doc.id}'),
        title: doc.label,
        lead: iconLead(LucideIcons.stickyNote),
        length: words > 0 ? formatWords(words) : 'Empty',
        updatedAt: doc.updatedAt,
        active: doc.filename == active,
        hint: searching ? 'Hold for options' : 'Hold for options, or hold and drag to move',
        onTap: () => widget.onOpen(doc.filename),
        onLongPress: searching ? () => _menu(data, doc) : null,
      );
    },
  );
}
