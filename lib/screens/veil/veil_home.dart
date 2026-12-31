import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import 'veil_kind_tile.dart';

/// Veil's front page: one search over the whole world, and a picture for each
/// kind of card. What is typed swaps the pictures for [results].
class VeilHome extends StatefulWidget {
  const VeilHome({super.key, required this.onKind, required this.results, this.lead});

  final ValueChanged<BibleEntityType> onKind;

  /// The cards answering to what was typed, never asked for a blank search.
  final Widget Function(String query) results;

  /// Drawn above the pictures, scrolling with them.
  final Widget? lead;

  @override
  State<VeilHome> createState() => _VeilHomeState();
}

class _VeilHomeState extends State<VeilHome> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _WorldSearch(controller: _query, onChanged: () => setState(() {})),
        ),
        Expanded(child: query.isEmpty ? _Kinds(onKind: widget.onKind, lead: widget.lead) : widget.results(query)),
      ],
    );
  }
}

/// The search: cut into the panel with no line around it, the glass in front.
class _WorldSearch extends StatelessWidget {
  const _WorldSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: DsGeom.row,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(color: Ds.panel, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      spacing: 10,
      children: [
        Icon(LucideIcons.search, size: 16, color: Ds.low),
        Expanded(
          child: TextField(
            controller: controller,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            onChanged: (_) => onChanged(),
            cursorColor: Ds.accent,
            style: DsStyle.ui(DsText.body, color: Ds.hi),
            decoration: InputDecoration.collapsed(
              hintText: 'Search your world',
              hintStyle: DsStyle.ui(DsText.body, color: Ds.low),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The kinds, two a row; terms close the page as a band of their own.
class _Kinds extends StatelessWidget {
  const _Kinds({required this.onKind, this.lead});
  final ValueChanged<BibleEntityType> onKind;
  final Widget? lead;

  static const _rows = [
    [BibleEntityType.character, BibleEntityType.place],
    [BibleEntityType.magic, BibleEntityType.creature],
    [BibleEntityType.organization, BibleEntityType.language],
  ];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.paddingOf(context).bottom),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?lead,
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            // Level with each other when one name runs to two lines.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final type in row) Expanded(child: VeilKindTile(type: type, onTap: () => onKind(type))),
                ],
              ),
            ),
          ),
        const SizedBox(height: 4),
        VeilKindTile(type: BibleEntityType.term, wide: true, onTap: () => onKind(BibleEntityType.term)),
      ],
    ),
  );
}
