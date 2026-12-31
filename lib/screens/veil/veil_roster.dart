import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/tone.dart';
import '../../veil/providers.dart';
import '../../veil/roster.dart';
import 'entity_screen.dart';
import 'veil_book_tabs.dart';
import '../../veil/cast.dart';
import 'cast_card.dart';
import 'cast_head.dart';
import 'next_to_unlock_card.dart';
import 'veil_empty_state.dart';
import 'veil_generate_callout.dart';
import 'veil_hidden_pile.dart';
import 'veil_stats_line.dart';

/// The roster: a fold-away search with the book tabs, every matching entity
/// of the page's kind, the hidden pile, and the count. The list is built, not
/// laid out — one row per item, so a 400-card bible costs what is on screen.
class VeilRoster extends ConsumerStatefulWidget {
  const VeilRoster({
    super.key,
    required this.projectId,
    required this.bible,
    required this.types,
    required this.hasChapters,
    required this.running,
    required this.onGenerate,
    required this.onAdd,
    required this.onUnhide,
    this.search,
  });

  final String projectId;
  final BibleResponse bible;

  /// The kinds shown: the one whose page this is, or all of them under the
  /// front page's search.
  final List<BibleEntityType> types;
  final bool hasChapters;
  final bool running;
  final VoidCallback onGenerate;

  /// Add an entry by hand; a null type leaves the kind to the page. It is
  /// named after the search, when it is the search that came up empty.
  final void Function(BibleEntityType? type, [String name]) onAdd;
  final Future<void> Function(BibleEntity entity) onUnhide;

  /// What another page is searching for, over this roster's own fold-away
  /// search: only the answers are drawn, with no head over them.
  final String? search;

  @override
  ConsumerState<VeilRoster> createState() => _VeilRosterState();
}

class _VeilRosterState extends ConsumerState<VeilRoster> {
  final _query = TextEditingController();
  String? _book;
  bool _hiddenOpen = false;

  /// Search and the tabs are narrowing tools, not the way around the bible —
  /// the list under them is. So they fold away and the names get the screen.
  bool _searchOpen = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Folding the search away also drops the narrowing: a short list whose
  /// reason is now hidden reads as a bible that lost entities.
  void _toggleSearch() => setState(() {
    if (_searchOpen) {
      _query.clear();
      _book = null;
      FocusScope.of(context).unfocus();
    }
    _searchOpen = !_searchOpen;
  });

  Future<void> _open(BibleEntity entity) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntityScreen(entityKey: entity.key)));
  }

  @override
  Widget build(BuildContext context) {
    final entities = widget.bible.entities;
    if (entities.isEmpty) {
      return VeilEmptyState(
        hasChapters: widget.hasChapters,
        running: widget.running,
        onGenerate: widget.onGenerate,
        onAdd: () => widget.onAdd(BibleEntityType.character),
      );
    }

    final dossiers = ref.watch(dossiersProvider(widget.projectId)).value ?? const <String, Dossier>{};
    final books = bookTabs(entities);
    final book = books.any((b) => b.id == _book) ? _book : null;
    final view = buildRoster(entities, query: _typed, types: widget.types, book: book);
    final rows = _rows(view, dossiers);

    return Column(
      children: [
        if (widget.search == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _SearchToggle(open: _searchOpen, onTap: _toggleSearch),
            ),
          ),
        if (_searchOpen) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: GkField(
              controller: _query,
              placeholder: 'Search names and aliases…',
              autocorrect: false,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (books.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: VeilBookTabs(
                books: books,
                value: book,
                projectId: widget.projectId,
                onChange: (id) => setState(() => _book = id),
              ),
            ),
        ],
        Expanded(
          child: Stack(
            children: [
              ListView.builder(
                padding: EdgeInsets.fromLTRB(8, _fadeHeight, 8, 40 + MediaQuery.paddingOf(context).bottom),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                itemCount: rows.length,
                itemBuilder: (context, i) => _draw(rows[i], view, dossiers),
              ),
              // The wall scrolls up into the page's own black under the
              // search rather than being cut at its edge.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _fadeHeight,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Ds.void_, Ds.void_.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// What the cards are narrowed to: the page above's search, or its own.
  String get _typed => widget.search ?? _query.text;

  /// The cast's own head and its one ask stand where the counts stand on the
  /// other kinds, and only over the whole wall: under a search or a book tab
  /// they would describe cards the list is not showing.
  bool get _cast => widget.types.contains(BibleEntityType.character);

  bool get _wholeCast => _cast && _typed.trim().isEmpty && _book == null;

  List<_Row> _rows(RosterView view, Map<String, Dossier> dossiers) {
    final entities = widget.bible.entities;
    final next = _wholeCast ? nextToUnlock(entities) : null;
    return [
      if (widget.search != null)
        ...const <_Row>[]
      else if (!widget.bible.hasExtraction)
        const _CalloutRow()
      else if (_cast)
        _CastHeadRow(castCount(entities))
      else
        const _StatsRow(),
      if (next != null) _UnlockRow(next),
      for (final group in view.groups) ...[
        // A search over several kinds names each one over its cards.
        if (widget.types.length > 1) _GroupHeadRow(group.type),
        // Every type is the desk's wall of cards.
        for (var i = 0; i < group.entities.length; i += _castPerRow)
          _CastRow(group.entities.skip(i).take(_castPerRow).toList(), i),
      ],
      if (view.groups.isEmpty) _EmptyRow(_emptyMessage(view), _addable()),
      if (view.hidden.isNotEmpty) const _HiddenRow(),
      _FooterRow(_count(view.groups.fold(0, (n, g) => n + g.entities.length))),
    ];
  }

  /// A search that finds nothing is usually a name the bible doesn't have
  /// yet, so the empty list offers it — unless a hidden card already answers
  /// to it, which the hidden pile is the way back to.
  String? _addable() {
    final query = _typed.trim();
    if (query.isEmpty || entityAnsweringTo(widget.bible.entities, query) != null) return null;
    return query;
  }

  String _emptyMessage(RosterView view) {
    final query = _typed.trim();
    if (query.isNotEmpty) return 'Nothing matches “$query”.';
    if (_book != null) return 'No ${_plural(2)} from the series appear in that book yet.';
    return 'No ${_plural(2)} yet.';
  }

  String _plural(int n) => widget.types.length > 1
      ? (n == 1 ? 'entry' : 'entries')
      : n == 1
      ? widget.types.single.label.toLowerCase()
      : widget.types.single.plural.toLowerCase();

  String _count(int n) => '$n ${_plural(n)}';

  Widget _draw(_Row row, RosterView view, Map<String, Dossier> dossiers) => switch (row) {
    _StatsRow() => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: VeilStatsLine(stats: bibleStats(widget.bible.entities, dossiers)),
    ),
    _CalloutRow() => Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: VeilGenerateCallout(
        hasChapters: widget.hasChapters,
        running: widget.running,
        onGenerate: widget.onGenerate,
      ),
    ),
    _GroupHeadRow(:final type) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Eyebrow(type.plural, color: typeTone(type)),
    ),
    _CastHeadRow(:final count) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: CastHead(count: count),
    ),
    _UnlockRow(:final next) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 26),
      child: NextToUnlockCard(next: next, seriesId: widget.bible.seriesId, deck: widget.bible.cardSet, onUnlock: () => _open(next.entity)),
    ),
    _CastRow(:final cards, :final start) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final (i, entity) in cards.indexed)
            Expanded(
              child: CastCard(
                entity: entity,
                seriesId: widget.bible.seriesId,
                deck: widget.bible.cardSet,
                tilt: isUnlocked(entity) ? 0 : _lean(start + i),
                onOpen: () => _open(entity),
              ),
            ),
          for (var i = cards.length; i < _castPerRow; i++) const Expanded(child: SizedBox.shrink()),
        ],
      ),
    ),
    _EmptyRow(:final message, :final addable) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: DsStyle.ui(DsText.body, color: Ds.low),
          ),
          if (addable != null) ...[
            const SizedBox(height: 16),
            GkButton(
              label: 'Add “$addable”',
              leading: Icon(LucideIcons.plus, size: 16, color: Ds.accent),
              onPressed: () => widget.onAdd(null, addable),
            ),
          ],
        ],
      ),
    ),
    _HiddenRow() => VeilHiddenPile(
      entities: view.hidden,
      open: _hiddenOpen,
      onToggle: () => setState(() => _hiddenOpen = !_hiddenOpen),
      onUnhide: widget.onUnhide,
    ),
    _FooterRow(:final text) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
      child: Text(text, style: DsStyle.ui(DsText.eyebrow, color: Ds.faint)),
    ),
  };
}

/// "▸ Search" — the hinge the search and the tabs fold away behind.
class _SearchToggle extends StatelessWidget {
  const _SearchToggle({required this.open, required this.onTap});
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onTap,
    semanticLabel: open ? 'Close search' : 'Search',
    builder: (context, pressed) {
      final ink = pressed ? Ds.soft : Ds.low;
      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(open ? LucideIcons.chevronDown : LucideIcons.chevronRight, size: 14, color: ink),
            const SizedBox(width: 6),
            Icon(LucideIcons.search, size: 14, color: ink),
            const SizedBox(width: 6),
            Text('Search', style: DsStyle.ui(DsText.ui, color: ink)),
          ],
        ),
      );
    },
  );
}

/// One row of the built list.
sealed class _Row {
  const _Row();
}

class _StatsRow extends _Row {
  const _StatsRow();
}

class _CalloutRow extends _Row {
  const _CalloutRow();
}

/// Cards side by side — fewer at the end of the wall.
class _CastRow extends _Row {
  const _CastRow(this.cards, this.start);
  final List<BibleEntity> cards;

  /// The first card's place on the wall, which its lean is read from.
  final int start;
}

class _GroupHeadRow extends _Row {
  const _GroupHeadRow(this.type);
  final BibleEntityType type;
}

class _CastHeadRow extends _Row {
  const _CastHeadRow(this.count);
  final CastCount count;
}

class _UnlockRow extends _Row {
  const _UnlockRow(this.next);
  final NextToUnlock next;
}

/// A face-down card's lean on the wall: a degree or two either way, fixed by
/// its place so the wall doesn't shuffle on every build.
/// How far the list fades out under the search.
const _fadeHeight = 28.0;

/// Two, so a card is big enough to read its name and its art.
const _castPerRow = 2;

double _lean(int place) => const [0.026, -0.017, -0.035, 0.017, 0.035, -0.026][place % 6];

class _EmptyRow extends _Row {
  const _EmptyRow(this.message, this.addable);
  final String message;

  /// The name the empty search offers to add, if it offers one.
  final String? addable;
}

class _HiddenRow extends _Row {
  const _HiddenRow();
}

class _FooterRow extends _Row {
  const _FooterRow(this.text);
  final String text;
}
