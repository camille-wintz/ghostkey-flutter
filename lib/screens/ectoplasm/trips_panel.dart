import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/trip_words.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../server/maps/api.dart';
import '../../ui/button.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';
import 'map_controls.dart';
import 'map_panel.dart';
import 'trip_bar.dart';
import 'trip_questions.dart';
import 'trip_timeline.dart';

/// A map's trips: the one in view as a figure and a line, opened out stop by
/// stop when pressed; the others as chips; and the door to plan another. One
/// that waits on the author, or found no way, says so in the line's place.
class TripsPanel extends ConsumerWidget {
  const TripsPanel({
    super.key,
    required this.mapKey,
    required this.map,
    required this.shown,
    required this.open,
    required this.onShow,
    required this.onOpen,
    required this.onPlan,
    required this.nav,
  });
  final MapKey mapKey;
  final MapDetail map;

  /// The trip in view; null when the map has none.
  final MapTrip? shown;

  /// It is opened out.
  final bool open;
  final ValueChanged<String> onShow;
  final ValueChanged<bool> onOpen;
  final VoidCallback onPlan;
  final Widget nav;

  static String _ends(MapTrip t) => '${placeNameCase(t.from)} to ${placeNameCase(t.to)}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(mapTripRunProvider(mapKey));
    final trip = shown;
    final routed = trip?.result.status == TripStatus.routed;
    final answering = run.running ? run.tag : null;

    Future<void> remove(MapTrip trip) async {
      final yes = await showConfirmSheet(
        context,
        eyebrow: 'Trips',
        title: 'Remove ${_ends(trip)}?',
        confirmLabel: 'Remove',
        destructive: true,
      );
      if (!yes) return;
      try {
        await deleteMapTrip(mapKey.projectId, mapKey.mapId, trip.id);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageFor(e))));
      }
      onOpen(false);
      ref.invalidate(mapProvider(mapKey));
    }

    final removing = trip == null
        ? null
        : MapIconButton(icon: LucideIcons.trash2, label: 'Remove this trip', onPressed: () => remove(trip));
    final opened = open && routed;

    return MapPanel(
      gap: opened ? 12 : 10,
      nav: nav,
      children: [
        if (opened) ...[
          MapPanelHead(
            title: tripDuration(trip!.result),
            line: wayWords(trip.result),
            actions: [
              removing!,
              MapIconButton(icon: LucideIcons.chevronDown, label: 'Fold the trip', onPressed: () => onOpen(false)),
            ],
          ),
          TripTimeline(result: trip.result),
          for (final note in trip.result.notes) MapQuiet(note, color: Ds.soft),
        ] else ...[
          MapPanelHead(
            title: trip == null
                ? 'No trips yet'
                : switch (trip.result.status) {
                    TripStatus.routed => tripDuration(trip.result),
                    TripStatus.asking => 'A question first',
                    TripStatus.noWay => 'No way through',
                    TripStatus.placeMissing => 'A place is gone',
                  },
            line: trip == null ? 'Plan one to see how long the way takes.' : _ends(trip),
            actions: [
              if (!routed && removing != null) removing,
              GkButton(
                label: 'Plan a trip',
                wide: true,
                lit: true,
                disabled: run.running,
                onPressed: onPlan,
                leading: const Icon(LucideIcons.plus, size: 16),
              ),
            ],
          ),
          if (trip != null)
            _inView(
              context,
              ref,
              trip,
              step: answering == trip.id ? run.progress?.label ?? 'Planning the trip…' : null,
            ),
        ],
        if (run.running && answering == null) MapQuiet(run.progress?.label ?? 'Finding the way…', color: Ds.accent300),
        if (run.error case final error?) MapQuiet(error, color: Ds.attention300),
        if (!opened && map.trips.length > 1)
          MapSideways(
            children: [
              for (final t in map.trips)
                if (t.id != trip?.id)
                  MapChip(
                    label: _ends(t),
                    leading: t.result.status == TripStatus.asking ? Dot(color: Ds.attention) : null,
                    onPressed: () => onShow(t.id),
                  ),
            ],
          ),
      ],
    );
  }

  Widget _inView(BuildContext context, WidgetRef ref, MapTrip trip, {required String? step}) {
    final r = trip.result;
    final blocked = r.fragments.where((f) => f.status == TripStatus.noWay).firstOrNull;
    return switch (r.status) {
      TripStatus.routed => Press(
        onPressed: () => onOpen(true),
        semanticLabel: 'Open the trip, stop by stop',
        builder: (context, pressed) => Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            color: pressed ? Ds.veilHi : Ds.veil,
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: TripBar(result: r),
        ),
      ),
      TripStatus.asking => TripQuestions(
        key: ValueKey(trip.id),
        mode: trip.mode,
        questions: r.questions,
        step: step,
        onAnswer: (answers) => ref.read(mapTripRunProvider(mapKey).notifier).answer(trip.id, answers),
      ),
      TripStatus.placeMissing => MapQuiet('No longer on the map: ${r.missing.join(', ')}.'),
      TripStatus.noWay => MapQuiet(
        blocked == null
            ? 'There is no way for ${trip.mode.isEmpty ? 'them' : trip.mode} on the map as it is drawn.'
            : 'From ${placeNameCase(blocked.from)} to ${placeNameCase(blocked.to)} there is no way for ${blocked.way} on the map as it is drawn.',
      ),
    };
  }
}
