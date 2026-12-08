import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/text.dart';
import '../../veil/roster.dart';
import '../../veil/tone.dart';

/// The fixed, always-knowable things about an entity — derived from the
/// bible itself, never from a model: what kind of thing it is, where it came
/// from, where it is first seen, what the plan and the notes add — the desk's
/// `BibleEntityFacts`. The card's spine, so the prose below never has to
/// restate where something first appears. The chapter count is not among
/// them: the chapter line under this says it, and opens what it counts.
class EntityFacts extends StatelessWidget {
  const EntityFacts({super.key, required this.entity});
  final BibleEntity entity;

  /// Each fact as its words, with the part worth reading picked out in ink.
  static List<(String, String, String)> _facts(BibleEntity entity) {
    // Only worth a line where it says something the others don't: chapters
    // the plan puts this entity in that it isn't already written into.
    final notedOnly = entity.notedChapters.where((f) => !entity.chapters.contains(f)).length;
    final first = entity.firstAppearance;
    return [
      (entity.isUser ? 'Added by you' : 'Found in the manuscript', '', ''),
      if (first != null) ('First seen in ', chapterLabel(first), ''),
      if (entity.plannedChapters.isNotEmpty) ('Planned for ', chapterCount(entity.plannedChapters.length), ''),
      if (notedOnly > 0) ('In your notes for ', chapterCount(notedOnly), ' not yet written'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final line = DsStyle.ui(DsText.ui, color: Ds.mid).copyWith(height: 20 / 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 20,
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: typeTone(entity.type),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: typeTone(entity.type).withValues(alpha: 0.6), blurRadius: 8)],
                ),
              ),
              Eyebrow(entity.type.label),
            ],
          ),
        ),
        for (final (lead, value, tail) in _facts(entity)) ...[
          const SizedBox(height: 4),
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
