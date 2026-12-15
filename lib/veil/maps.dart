import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/maps.dart';
import '../server/jobs/job_run.dart';
import '../server/maps/api.dart';
import '../server/providers.dart';

/// The series' maps, for Veil's Maps tab: made (new_map.dart), changed by
/// asking (map_chat.dart), read, who is where on them, and their trips.
final mapsProvider = FutureProvider.autoDispose.family<List<MapSummary>, String>(
  (ref, projectId) => listMaps(projectId),
);

typedef MapKey = ({String projectId, String mapId});

/// One map, opened.
final mapProvider = FutureProvider.autoDispose.family<MapDetail, MapKey>(
  (ref, key) => getMap(key.projectId, key.mapId),
);

/// The book's place index — who is where, chapter by chapter — or null
/// before its first run.
final placeIndexProvider = FutureProvider.autoDispose.family<PlaceIndex?, String>(
  (ref, projectId) => latestPlaceIndex(projectId),
);

/// The `place_index` run. The first read of a book is the author's press (it
/// spends credits); after that, opening a map brings it up to date, which
/// reads only chapters edited since.
class PlaceIndexRun extends JobRun {
  PlaceIndexRun(String projectId) : super((projectId: projectId, kind: 'place_index', subject: null));

  @override
  Duration get patience => const Duration(minutes: 15);

  Future<void> read() => start(const {});

  @override
  void onLanded() {
    ref.invalidate(placeIndexProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final placeIndexRunProvider = NotifierProvider.autoDispose.family<PlaceIndexRun, JobRunState, String>(
  PlaceIndexRun.new,
);

/// The trip being asked for, ready to send.
typedef TripAsk = ({String from, String to, String how, MapPoint? fromAt, MapPoint? toAt});

/// A `map_trip` run: a new trip, or the answers to one that asks. The planner
/// reads the books and may come back with questions; either way the trip is
/// kept on the map, and [keptTrip] names it once the run lands.
class MapTripRun extends JobRun {
  MapTripRun(MapKey map) : _map = map, super((projectId: map.projectId, kind: 'map_trip', subject: map.mapId));
  final MapKey _map;

  /// The trip a run of this page's left on the map.
  String? keptTrip;

  @override
  Duration get patience => const Duration(minutes: 10);

  Future<void> plan(TripAsk ask) {
    keptTrip = null;
    List<double>? at(MapPoint? p) => p == null ? null : [p.$1, p.$2];
    return start({
      'map_id': _map.mapId,
      'from': ask.from,
      'to': ask.to,
      if (ask.how.isNotEmpty) 'how': ask.how,
      if (ask.fromAt != null) 'from_at': at(ask.fromAt),
      if (ask.toAt != null) 'to_at': at(ask.toAt),
    });
  }

  /// The author's answer to each question [tripId] asks; it is planned again
  /// with them.
  Future<void> answer(String tripId, List<({String questionId, String optionId, String? text})> answers) {
    keptTrip = null;
    return start({
      'map_id': _map.mapId,
      'trip_id': tripId,
      'answers': [
        for (final a in answers)
          {
            'question_id': a.questionId,
            'option_id': a.optionId,
            if (a.text != null && a.text!.isNotEmpty) 'text': a.text,
          },
      ],
    }, tag: tripId);
  }

  @override
  void onFinished(Object? result) {
    final trip = result is Map ? result['trip_id'] : null;
    keptTrip = trip is String ? trip : null;
  }

  @override
  void onLanded() {
    ref.invalidate(mapProvider(_map));
    ref.invalidate(quotaProvider);
  }
}

final mapTripRunProvider = NotifierProvider.autoDispose.family<MapTripRun, JobRunState, MapKey>(MapTripRun.new);
