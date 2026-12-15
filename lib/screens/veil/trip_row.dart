import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';
import '../../veil/map_lettering.dart';
import '../../veil/trip_words.dart';

/// A trip not in view: its ends and how long it takes, or what it waits on.
/// Pressing it shows it on the map.
class TripRow extends StatelessWidget {
  const TripRow({super.key, required this.trip, required this.onShow});
  final MapTrip trip;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final r = trip.result;
    final asking = r.status == TripStatus.asking;
    final way = r.fragments.length == 1 ? ' · ${r.fragments.first.way}' : '';
    final line = switch (r.status) {
      TripStatus.asking =>
        r.questions.length == 1 ? "One question before it's planned" : "A few questions before it's planned",
      TripStatus.routed => '${tripDuration(r)}$way',
      TripStatus.placeMissing => 'A place is no longer on the map',
      TripStatus.noWay => 'No way through on this map',
    };
    return Press(
      onPressed: onShow,
      semanticLabel: 'Show ${placeNameCase(trip.from)} to ${placeNameCase(trip.to)} on the map',
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: pressed ? Ds.veil : null, borderRadius: BorderRadius.circular(DsGeom.radius)),
        child: Row(
          children: [
            if (asking) ...[Dot(color: Ds.attention, size: 8), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${placeNameCase(trip.from)} to ${placeNameCase(trip.to)}',
                    style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
                  ),
                  Text(line, style: DsStyle.ui(DsText.ui, color: asking ? Ds.attention300 : Ds.mid)),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18, color: Ds.low),
          ],
        ),
      ),
    );
  }
}
