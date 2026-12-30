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

/// The blank of "From … to … by …" being filled.
enum TripSlot { from, to, how }

class TripDraftState {
  const TripDraftState({this.from, this.to, this.how = '', this.slot = TripSlot.from});
  final TripEnd? from;
  final TripEnd? to;
  final String how;
  final TripSlot slot;

  TripEnd? end(TripSide side) => side == TripSide.from ? from : to;

  /// The end the next press on the map sets; null while the way is asked for.
  TripSide? get placing => switch (slot) {
    TripSlot.from => TripSide.from,
    TripSlot.to => TripSide.to,
    TripSlot.how => null,
  };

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

  void open(TripSlot slot) => state = TripDraftState(from: state.from, to: state.to, how: state.how, slot: slot);

  /// Fill the open end; the next empty blank opens, and the way is last.
  void setEnd(TripEnd end) {
    final side = state.placing;
    if (side == null) return;
    final from = side == TripSide.from ? end : state.from;
    final to = side == TripSide.to ? end : state.to;
    state = TripDraftState(
      from: from,
      to: to,
      how: state.how,
      slot: from == null ? TripSlot.from : (to == null ? TripSlot.to : TripSlot.how),
    );
  }

  /// A press on the map: it lands in the open end, if one is open.
  void pick(List<MapPlace> places, MapPoint point) => setEnd(tripEndAt(places, point));

  void setHow(String how) => state = TripDraftState(from: state.from, to: state.to, how: how, slot: state.slot);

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
