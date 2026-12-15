import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../veil/map_lettering.dart';
import '../../veil/map_places.dart';
import 'map_ask_chip.dart';

/// A place tapped on the map: its name, what kind of place it is, and the
/// changes most asked of one, each a sentence started in the map's
/// conversation for the author to finish. Answers with that sentence, or null.
Future<String?> showPlaceSheet(BuildContext context, MapPlace place) {
  final name = placeNameCase(place.name);
  return showGkSheet<String>(
    context,
    header: SheetHeader(eyebrow: _kindWord(place.kind), onClose: () => Navigator.of(context).pop()),
    builder: (context) {
      void ask(String words) => Navigator.of(context).pop(words);
      return Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BrandTitle(name),
            const SizedBox(height: 6),
            Text(
              'Say what should change and the map is drawn again. Everything else stays where it is.',
              style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 3.6,
              children: [
                MapAskChip(label: 'Rename', onPressed: () => ask(MapAsks.rename(name))),
                MapAskChip(label: 'Change what it is', onPressed: () => ask(MapAsks.recast(name))),
                MapAskChip(label: 'Move it', onPressed: () => ask(MapAsks.move(name))),
                MapAskChip(label: 'Take it off', color: Ds.attention300, onPressed: () => ask(MapAsks.remove(name))),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// The drawing's kind, as the eyebrow over the name.
String _kindWord(String kind) => switch (kind) {
  '' => 'Place',
  _ => '${kind[0].toUpperCase()}${kind.substring(1).replaceAll('_', ' ')}',
};
