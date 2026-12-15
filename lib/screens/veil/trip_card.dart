import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/map_lettering.dart';
import '../../veil/trip_words.dart';
import 'trip_fragment_view.dart';
import 'trip_questions.dart';

/// The trip in view: how long it takes as the big figure, how far beside it,
/// each part of the way, then what is worth knowing. One the planner has
/// questions about shows those instead.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, required this.step, required this.onAnswer, required this.onRemove});
  final MapTrip trip;

  /// What the planner is doing with this trip's answers; null otherwise.
  final String? step;
  final Future<void> Function(List<TripAnswer> answers) onAnswer;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final r = trip.result;
    final italic = DsStyle.prose(const DsStep(16, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic);
    final parts = r.fragments.length;
    final distance = distanceWords(r.distance, r.unit);
    final way = r.fragments.firstOrNull?.way ?? trip.mode;
    final blocked = r.fragments.where((f) => f.status == TripStatus.noWay).firstOrNull;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      decoration: BoxDecoration(
        color: r.status == TripStatus.asking ? Ds.veil : Ds.surf,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: BrandTitle(
                  '${placeNameCase(trip.from)} to ${placeNameCase(trip.to)}',
                  size: BrandTitleSize.chrome,
                ),
              ),
              Press(
                onPressed: onRemove,
                semanticLabel: 'Remove this trip',
                builder: (context, pressed) => SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(LucideIcons.x, size: 16, color: pressed ? Ds.soft : Ds.low),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: switch (r.status) {
              TripStatus.asking => TripQuestions(
                mode: trip.mode,
                questions: r.questions,
                step: step,
                onAnswer: onAnswer,
              ),
              TripStatus.placeMissing => Text('No longer on the map: ${r.missing.join(', ')}.', style: italic),
              TripStatus.noWay => Text(
                blocked == null
                    ? 'No way through for $way on the map as it is drawn.'
                    : 'No way through from ${placeNameCase(blocked.from)} to ${placeNameCase(blocked.to)} for ${blocked.way} on the map as it is drawn.',
                style: italic,
              ),
              TripStatus.routed => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 10,
                    children: [
                      Text(tripDuration(r), style: DsStyle.prose(DsText.title)),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(parts > 1 ? '$distance, in $parts parts' : '$distance, $way', style: italic),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final f in r.fragments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TripFragmentView(fragment: f, unit: r.unit, alone: parts == 1),
                    ),
                  for (final note in r.notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(note, style: DsStyle.ui(const DsStep(14, 20), color: Ds.soft)),
                    ),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }
}
