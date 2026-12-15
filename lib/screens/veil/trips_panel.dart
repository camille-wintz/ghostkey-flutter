import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../server/maps/api.dart';
import '../../ui/button.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/progress_line.dart';
import '../../ui/text.dart';
import '../../veil/map_lettering.dart';
import '../../veil/maps.dart';
import 'trip_card.dart';
import 'trip_row.dart';

/// A map's trips: the one in view as its card, the others as rows under it,
/// and the door to plan another.
class TripsPanel extends ConsumerWidget {
  const TripsPanel({
    super.key,
    required this.mapKey,
    required this.map,
    required this.shown,
    required this.onShow,
    required this.onPlan,
  });
  final MapKey mapKey;
  final MapDetail map;

  /// The trip in view; null shows none.
  final MapTrip? shown;
  final ValueChanged<String> onShow;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(mapTripRunProvider(mapKey));
    final trips = map.trips;
    final others = trips.where((t) => t.id != shown?.id).toList();
    final answering = run.running ? run.tag : null;

    Future<void> remove(MapTrip trip) async {
      final yes = await showConfirmSheet(
        context,
        eyebrow: 'Trips',
        title: 'Remove ${placeNameCase(trip.from)} to ${placeNameCase(trip.to)}?',
        confirmLabel: 'Remove',
        destructive: true,
      );
      if (!yes) return;
      try {
        await deleteMapTrip(mapKey.projectId, mapKey.mapId, trip.id);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageFor(e))));
      }
      ref.invalidate(mapProvider(mapKey));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            Expanded(child: Eyebrow(trips.length == 1 ? '1 trip' : '${trips.length} trips')),
            GkButton(
              label: 'Plan a trip',
              onPressed: run.running ? null : onPlan,
              disabled: run.running,
              leading: const Icon(LucideIcons.plus, size: 16),
            ),
          ],
        ),
        if (run.running && answering == null) ProgressLine(run.progress?.label ?? 'Finding the way…'),
        if (run.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Text(run.error!, style: DsStyle.ui(DsText.ui, color: Ds.attention300)),
          ),
        const SizedBox(height: 10),
        if (trips.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Text(
              'No trips on this map yet. Plan one to see how long the way takes, and what it crosses.',
              style: DsStyle.prose(const DsStep(16, 22), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        if (shown != null)
          TripCard(
            trip: shown!,
            step: answering == shown!.id ? (run.progress?.label ?? 'Planning the trip…') : null,
            onAnswer: (answers) => ref.read(mapTripRunProvider(mapKey).notifier).answer(shown!.id, answers),
            onRemove: () => remove(shown!),
          ),
        const SizedBox(height: 4),
        for (final t in others) TripRow(trip: t, onShow: () => onShow(t.id)),
      ],
    );
  }
}
