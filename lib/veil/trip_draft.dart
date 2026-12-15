import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/maps.dart';
import 'map_lettering.dart';
import 'maps.dart';

/// One end of a trip being asked for: one of the map's places, or a dot the
/// author put on the picture.
typedef TripEnd = ({String name, MapPoint? at});

enum TripSide { from, to }

/// A dot this close to a place, in drawing units, is that place.
const _snap = 16.0;

/// Where a press on the picture lands as an end: the place it is on, else a
/// dot named for the nearest place.
TripEnd tripEndAt(List<MapPlace> places, MapPoint point) {
  MapPlace? nearest;
  var best = double.infinity;
  for (final p in places) {
    final d = math.sqrt(math.pow(p.x - point.$1, 2) + math.pow(p.y - point.$2, 2));
    if (d < best) {
      best = d;
      nearest = p;
    }
  }
  if (nearest != null && best <= _snap) return (name: nearest.name, at: null);
  double round(double v) => (v * 10).roundToDouble() / 10;
  return (
    name: nearest == null ? 'A spot on the map' : 'Near ${placeNameCase(nearest.name)}',
    at: (round(point.$1), round(point.$2)),
  );
}

class TripDraftState {
  const TripDraftState({this.from, this.to, this.how = '', this.placing});
  final TripEnd? from;
  final TripEnd? to;
  final String how;

  /// The end the next press on the map sets; null when none is asked for.
  final TripSide? placing;

  TripEnd? end(TripSide side) => side == TripSide.from ? from : to;

  /// Ready to plan: two ends that aren't the same place.
  TripAsk? get ask {
    final f = from, t = to;
    if (f == null || t == null) return null;
    if (f.at == null && t.at == null && f.name == t.name) return null;
    return (from: f.name, to: t.name, how: how.trim(), fromAt: f.at, toAt: t.at);
  }
}

/// The trip being asked for on one map, before it is planned.
class TripDraft extends Notifier<TripDraftState> {
  TripDraft(this.key);
  final MapKey key;

  @override
  TripDraftState build() => const TripDraftState();

  void setEnd(TripSide side, TripEnd? end) => state = TripDraftState(
    from: side == TripSide.from ? end : state.from,
    to: side == TripSide.to ? end : state.to,
    how: state.how,
    placing: state.placing == side ? null : state.placing,
  );

  void setHow(String how) => state = TripDraftState(from: state.from, to: state.to, how: how, placing: state.placing);

  /// Ask for (or stop asking for) [side] on the map.
  void togglePlacing(TripSide side) => state = TripDraftState(
    from: state.from,
    to: state.to,
    how: state.how,
    placing: state.placing == side ? null : side,
  );

  /// A press on the map while an end is being placed: it lands there, and the
  /// other end is asked for next while it is still open.
  void pick(List<MapPlace> places, MapPoint point) {
    final side = state.placing;
    if (side == null) return;
    final end = tripEndAt(places, point);
    final other = side == TripSide.from ? TripSide.to : TripSide.from;
    state = TripDraftState(
      from: side == TripSide.from ? end : state.from,
      to: side == TripSide.to ? end : state.to,
      how: state.how,
      placing: state.end(other) == null ? other : null,
    );
  }

  void reset() => state = const TripDraftState();
}

final tripDraftProvider = NotifierProvider.autoDispose.family<TripDraft, TripDraftState, MapKey>(TripDraft.new);

/// Where each end stands on the sheet, for the map to mark.
({MapPoint? from, MapPoint? to}) draftDots(TripDraftState draft, List<MapPlace> places) {
  MapPoint? spot(TripEnd? end) {
    if (end == null) return null;
    if (end.at != null) return end.at;
    final place = places.where((p) => p.name == end.name).firstOrNull;
    return place == null ? null : (place.x, place.y);
  }

  return (from: spot(draft.from), to: spot(draft.to));
}
