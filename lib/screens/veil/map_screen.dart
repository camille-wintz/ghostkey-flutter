import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../server/jobs/job_run.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../veil/map_chat.dart';
import '../../veil/map_marks.dart';
import '../../veil/map_places.dart';
import '../../veil/maps.dart';
import '../../veil/providers.dart';
import '../../veil/trip_draft.dart';
import '../../veil/who_is_where.dart';
import '../../veil/whereabouts.dart';
import 'map_change_panel.dart';
import 'map_stage.dart';
import 'map_tab_switch.dart';
import 'place_sheet.dart';
import 'plan_trip_panel.dart';
import 'trips_panel.dart';
import 'who_is_where_panel.dart';

/// One map: its picture on top, pinched to zoom, and a panel under it that
/// is who is where (a chapter at a time, rings on the map), the trips (the
/// one in view drawn on the map, its card in the panel) or the form that
/// plans one, or the map's own conversation, which draws it again from what
/// the author asks (a tapped place starts a sentence there). A map not drawn
/// yet is its conversation alone, asking what the book leaves open.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, required this.projectId, required this.summary});
  final String projectId;
  final MapSummary summary;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  late final MapKey _key = (projectId: widget.projectId, mapId: widget.summary.id);
  MapTab _tab = MapTab.whoIsWhere;
  bool _planning = false;
  String? _shownTrip;

  /// A sentence started from the map, waiting for the conversation's composer.
  final ValueNotifier<String?> _ask = ValueNotifier(null);

  @override
  void dispose() {
    _ask.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bringIndexUpToDate());
  }

  /// Once the book has an index, opening a map reads the chapters edited
  /// since — cheap, and what is drawn stays up meanwhile.
  Future<void> _bringIndexUpToDate() async {
    final index = await ref.read(placeIndexProvider(widget.projectId).future).catchError((_) => null);
    if (index == null || !mounted) return;
    final run = ref.read(placeIndexRunProvider(widget.projectId));
    if (!run.running) await ref.read(placeIndexRunProvider(widget.projectId).notifier).read();
  }

  void _show(String tripId) => setState(() => _shownTrip = tripId);

  void _setTab(MapTab tab) => setState(() {
    _tab = tab;
    _planning = false;
    ref.read(tripDraftProvider(_key).notifier).reset();
  });

  @override
  Widget build(BuildContext context) {
    // A trip planned from here lands in view, its card open.
    ref.listen<JobRunState>(mapTripRunProvider(_key), (prev, next) {
      if (prev?.running != true || next.running || next.error != null) return;
      final kept = ref.read(mapTripRunProvider(_key).notifier).keptTrip;
      if (kept == null) return;
      ref.read(tripDraftProvider(_key).notifier).reset();
      setState(() {
        _shownTrip = kept;
        _planning = false;
        _tab = MapTab.trips;
      });
    });

    // Held here, not in the panel: a reading goes on while the trips are in
    // front, and its end has to be seen.
    ref.listen<JobRunState>(placeIndexRunProvider(widget.projectId), (_, _) {});

    final map = ref.watch(mapProvider(_key));
    final redrawing = ref.watch(mapRedrawWatchProvider(_key));
    final Widget body = switch (map) {
      AsyncValue(:final value?) => _body(value, redrawing: redrawing),
      AsyncError(:final error) => StateScreen(
        message: 'Could not open this map.',
        detail: messageFor(error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(mapProvider(_key)),
      ),
      _ => const StateScreen(spinner: true, message: 'Unrolling the map…'),
    };
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          children: [
            RoomTitleBar(title: widget.summary.name, onBack: () => Navigator.of(context).pop()),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Future<void> _tapPlace(MapDetail map, MapPoint point) async {
    final place = placeAt(map.drawing.places, point);
    if (place == null) return;
    final words = await showPlaceSheet(context, place);
    if (words != null && mounted) _ask.value = words;
  }

  Widget _body(MapDetail map, {required bool redrawing}) {
    final url = seriesAssetUrl(map.picture?.seriesId, map.picture?.assetId);
    if (!map.drawn || url == null) {
      return Container(
        color: Ds.panel,
        child: MapChangePanel(mapKey: _key, ask: _ask, drawn: false),
      );
    }
    final shown = _shownTripOf(map);
    final draft = ref.watch(tripDraftProvider(_key));

    return LayoutBuilder(
      builder: (context, box) {
        final mapHeight = box.maxHeight * (_planning || _tab == MapTab.change ? 0.4 : 0.46);
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: mapHeight + 24,
              child: AnimatedOpacity(
                duration: DsMotion.screenIn,
                opacity: redrawing ? 0.55 : 1,
                child: MapStage(
                  url: url,
                  drawing: map.drawing,
                  marks: _marks(map, shown, draft),
                  onTap: switch ((_planning, _tab)) {
                    (true, _) when draft.placing != null =>
                      (point) => ref.read(tripDraftProvider(_key).notifier).pick(map.drawing.places, point),
                    (false, MapTab.change) => (point) => _tapPlace(map, point),
                    _ => null,
                  },
                ),
              ),
            ),
            if (!_planning)
              Positioned(
                top: 10,
                left: 0,
                right: 0,
                child: Center(
                  child: MapTabSwitch(tab: _tab, onTab: _setTab),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: mapHeight,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Ds.panel,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: !_planning && _tab == MapTab.change
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: MapChangePanel(mapKey: _key, ask: _ask, drawn: true),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                        child: _panel(map, shown),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _panel(MapDetail map, MapTrip? shown) {
    if (_planning) return PlanTripPanel(mapKey: _key, map: map, onClose: () => _setTab(MapTab.trips));
    return switch (_tab) {
      MapTab.whoIsWhere => WhoIsWherePanel(mapKey: _key, map: map),
      MapTab.change => const SizedBox.shrink(),
      MapTab.trips => TripsPanel(
        mapKey: _key,
        map: map,
        shown: shown,
        onShow: _show,
        onPlan: () => setState(() => _planning = true),
      ),
    };
  }

  /// The trip in view: the one picked, else the newest that is planned.
  MapTrip? _shownTripOf(MapDetail map) =>
      map.trips.where((t) => t.id == _shownTrip).firstOrNull ??
      map.trips.where((t) => t.result.status == TripStatus.routed).lastOrNull ??
      map.trips.lastOrNull;

  MapMarks _marks(MapDetail map, MapTrip? shown, TripDraftState draft) {
    if (_planning) return draftMarks(draftDots(draft, map.drawing.places), placingEnd: draft.placing == TripSide.to);
    if (_tab == MapTab.change) return MapMarks.none;
    if (_tab == MapTab.trips) return shown == null ? MapMarks.none : tripMarks(shown);
    final index = ref.watch(placeIndexProvider(widget.projectId)).value;
    if (index == null) return MapMarks.none;
    final positions = positionsFor(map.drawing, index, ref.watch(whoIsWhereProvider(_key)));
    return positions == null ? MapMarks.none : whereaboutsMarks(positions, castOf(index));
  }
}
