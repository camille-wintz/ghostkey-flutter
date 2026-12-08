import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../veil/roster.dart';

/// The fixed, always-knowable things about an entity — derived from the
/// bible itself, never from a model: what the plan and the notes add — the
/// desk's `BibleEntityFacts`, less its kind, its source and where it is first
/// seen, which Cleo took off the phone's card on 2026-12-08. The card's spine, so the prose below never has to
/// restate where something first appears. The chapter count is not among
/// them: the chapter line under this says it, and opens what it counts.
class EntityFacts extends StatelessWidget {
  const EntityFacts({super.key, required this.entity});
  final BibleEntity entity;

  /// Each fact as its words, with the part worth reading picked out in ink.
  static List<(String, String, String)> facts(BibleEntity entity) {
    // Only worth a line where it says something the others don't: chapters
    // the plan puts this entity in that it isn't already written into.
    final notedOnly = entity.notedChapters.where((f) => !entity.chapters.contains(f)).length;
    return [
      if (entity.plannedChapters.isNotEmpty) ('Planned for ', chapterCount(entity.plannedChapters.length), ''),
      if (notedOnly > 0) ('In your notes for ', chapterCount(notedOnly), ' not yet written'),
    ];
  }

  /// Nothing to say: the card leaves the slot out.
  static bool hasContent(BibleEntity entity) => facts(entity).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final line = DsStyle.ui(DsText.ui, color: Ds.mid).copyWith(height: 20 / 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, (lead, value, tail)) in facts(entity).indexed) ...[
          if (i > 0) const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              style: line,
              children: [
                TextSpan(text: lead),
                if (value.isNotEmpty)
                  TextSpan(
                    text: value,
                    style: TextStyle(color: Ds.ink),
                  ),
                if (tail.isNotEmpty) TextSpan(text: tail),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
