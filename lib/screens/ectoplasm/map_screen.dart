import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../server/jobs/job_run.dart';
import '../../ui/state_screen.dart';
import '../../ectoplasm/map_chat.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/map_marks.dart';
import '../../ectoplasm/map_places.dart';
import '../../ectoplasm/maps.dart';
import '../../veil/providers.dart';
import '../../ectoplasm/trip_draft.dart';
import '../../ectoplasm/stays.dart';
import '../../ectoplasm/who_is_where.dart';
import '../../ectoplasm/whereabouts.dart';
import 'map_change_panel.dart';
import 'map_frame.dart';
import 'map_nav.dart';
import 'map_stage.dart';
import 'place_panel.dart';
import 'plan_trip_panel.dart';
import 'trips_panel.dart';
import 'who_is_where_panel.dart';

/// One map, as the whole screen: its picture, pinched to zoom, and one panel
/// over its foot that is who is where, the trips, or what should change — or
/// a place that was tapped, or the sentence that plans a trip. A map not drawn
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

  /// The trip in view is opened out, stop by stop.
  bool _tripOpen = false;

  /// The place that was tapped.
  MapPlace? _place;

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

  void _setTab(MapTab tab) => setState(() {
    _tab = tab;
    _planning = false;
    _tripOpen = false;
    _place = null;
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
        _tripOpen = true;
        _tab = MapTab.trips;
      });
    });

    // Held here, not in the panel: a reading goes on while the trips are in
    // front, and its end has to be seen.
    ref.listen<JobRunState>(placeIndexRunProvider(widget.projectId), (_, _) {});

    final map = ref.watch(mapProvider(_key));
    return PopScope(
      canPop: !_inside,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _stepOut();
      },
      child: switch (map) {
        AsyncValue(:final value?) => _body(value),
        AsyncError(:final error) => _page(
          StateScreen(
            message: 'Could not open this map.',
            detail: messageFor(error),
            actionLabel: 'Try Again',
            onAction: () => ref.invalidate(mapProvider(_key)),
          ),
        ),
        _ => _page(const StateScreen(spinner: true, message: 'Unrolling the map…')),
      },
    );
  }

  /// Something is open over the map that back closes first.
  bool get _inside => _place != null || _planning || _tripOpen;

  void _stepOut() {
    if (_place != null) return setState(() => _place = null);
    if (_planning) return _setTab(MapTab.trips);
    setState(() => _tripOpen = false);
  }

  void _back() => Navigator.of(context).maybePop();

  /// The page before there is a picture to be the page.
  Widget _page(Widget body) => Scaffold(
    backgroundColor: Ds.void_,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 16, 0),
            child: MapHeader(title: widget.summary.name, onBack: _back, backLabel: 'Back to all maps'),
          ),
          Expanded(child: body),
        ],
      ),
    ),
  );

  /// A change started from a place: the sentence waits in the conversation.
  void _askFor(String words) {
    _setTab(MapTab.change);
    _ask.value = words;
  }

  Widget _body(MapDetail map) {
    final url = seriesAssetUrl(map.picture?.seriesId, map.picture?.assetId);
    if (!map.drawn || url == null) return _page(MapChangePanel(mapKey: _key, ask: _ask));
    final redrawing = ref.watch(mapRedrawWatchProvider(_key));
    final shown = _shownTripOf(map);
    final draft = ref.watch(tripDraftProvider(_key));
    final place = _place;
    return MapFrame(
      title: _inside ? null : widget.summary.name,
      onBack: _back,
      backLabel: _inside ? 'Back to the map' : 'Back to all maps',
      stage: AnimatedOpacity(
        duration: DsMotion.screenIn,
        opacity: redrawing ? 0.55 : 1,
        child: MapStage(
          image: NetworkImage(url),
          drawing: map.drawing,
          marks: _marks(map, shown, draft),
          focus: place == null ? null : (place.x, place.y),
          onTap: switch ((_planning, _tab)) {
            (true, _) => (point) => ref.read(tripDraftProvider(_key).notifier).pick(map.drawing.places, point),
            (false, MapTab.trips) => null,
            _ => (point) => setState(() => _place = placeAt(map.drawing.places, point) ?? _place),
          },
        ),
      ),
      panel: _panel(map, shown),
    );
  }

  Widget _panel(MapDetail map, MapTrip? shown) {
    if (_place case final place?) {
      return PlacePanel(
        mapKey: _key,
        place: place,
        onAsk: _askFor,
        onOpenMap: (own) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MapScreen(projectId: widget.projectId, summary: own),
          ),
        ),
        onClose: () => setState(() => _place = null),
      );
    }
    if (_planning) return PlanTripPanel(mapKey: _key, map: map, onClose: () => _setTab(MapTab.trips));
    final nav = MapNav(tab: _tab, onTab: _setTab);
    return switch (_tab) {
      MapTab.whoIsWhere => WhoIsWherePanel(mapKey: _key, map: map, nav: nav),
      MapTab.change => MapChangePanel(mapKey: _key, ask: _ask, nav: nav, example: _example(map)),
      MapTab.trips => TripsPanel(
        mapKey: _key,
        map: map,
        shown: shown,
        open: _tripOpen,
        onShow: (id) => setState(() => _shownTrip = id),
        onOpen: (open) => setState(() => _tripOpen = open),
        onPlan: () => setState(() => _planning = true),
        nav: nav,
      ),
    };
  }

  /// A change that could be asked of this very map.
  String? _example(MapDetail map) {
    final place = map.drawing.places.lastOrNull;
    return place == null ? null : 'Move ${placeNameCase(place.name)} to the coast…';
  }

  /// The trip in view: the one picked, else the newest that is planned.
  MapTrip? _shownTripOf(MapDetail map) =>
      map.trips.where((t) => t.id == _shownTrip).firstOrNull ??
      map.trips.where((t) => t.result.status == TripStatus.routed).lastOrNull ??
      map.trips.lastOrNull;

  MapMarks _marks(MapDetail map, MapTrip? shown, TripDraftState draft) {
    if (_place case final place?) return MapMarks(ring: (place.x, place.y));
    if (_planning) return draftMarks(draft, map.drawing.places);
    return switch (_tab) {
      MapTab.change => MapMarks.none,
      MapTab.trips => shown == null ? MapMarks.none : tripMarks(shown),
      MapTab.whoIsWhere => _whoMarks(map),
    };
  }

  MapMarks _whoMarks(MapDetail map) {
    final index = ref.watch(placeIndexProvider(widget.projectId)).value;
    // Before the first reading there is nobody to show: the map as it is.
    if (index == null || index.chapters.isEmpty) return MapMarks.none;
    final selection = ref.watch(whoIsWhereProvider(_key));
    final positions = positionsFor(map.drawing, index, selection);
    if (positions == null) return MapMarks.dark;
    final cast = castOf(index);
    if (!selection.range) return crowdMarks(positions, cast);
    final name = followedIn(positions, selection);
    if (name == null) return MapMarks.dark;
    final span = spanOf(selection, index.chapters.length);
    return stayMarks(
      staysOf(map.drawing, index, name, first: span.first, last: span.last),
      map.trips,
      name: name,
      cast: cast,
    );
  }
}
