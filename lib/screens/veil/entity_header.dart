import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../veil/roster.dart';

/// The entity's identity under its portrait, centred: the name as the page's
/// title and, as tags, the other names it answers to — the desk's
/// `BibleEntityHeader`. While editing, the aliases (a reading fact) give way
/// to the manuscript's own spelling when the author corrected it.
///
/// No one-line summary, though the roster's card carries one: the dossier's
/// own opening paragraph is further down this page, and the summary is its
/// first sentence.
class EntityHeader extends StatelessWidget {
  const EntityHeader({super.key, required this.entity, this.editing = false});
  final BibleEntity entity;
  final bool editing;

  static bool _renamed(BibleEntity entity) =>
      !entity.isUser && entity.extractedName.isNotEmpty && entity.name != entity.extractedName;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(
          titleCase(entity.name),
          textAlign: TextAlign.center,
          style: DsStyle.prose(DsText.display, weight: FontWeight.w600, color: Ds.hi),
        ),
      ),
      if (!editing && entity.aliases.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final alias in entity.aliases)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(DsGeom.radius)),
                child: Text(titleCase(alias), style: DsStyle.ui(DsText.ui, color: Ds.soft)),
              ),
          ],
        ),
      ],
      if (editing && _renamed(entity)) ...[
        const SizedBox(height: 12),
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            style: DsStyle.ui(DsText.ui, color: Ds.low),
            children: [
              const TextSpan(text: 'Renamed from '),
              TextSpan(
                text: entity.extractedName,
                style: TextStyle(color: Ds.mid),
              ),
              const TextSpan(text: " — the manuscript's own spelling still matches this card."),
            ],
          ),
        ),
      ],
    ],
  );
}
