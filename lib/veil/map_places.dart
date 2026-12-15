import 'dart:math' as math;

import '../server/dto/maps.dart';

/// A press this close to a place, in drawing units, is that place — looser
/// than a trip end's, since a fingertip is the whole of the aim here.
const _reach = 28.0;

/// The place a press on the picture lands on, or null when it is on none.
MapPlace? placeAt(List<MapPlace> places, MapPoint point) {
  MapPlace? nearest;
  var best = _reach;
  for (final p in places) {
    final d = math.sqrt(math.pow(p.x - point.$1, 2) + math.pow(p.y - point.$2, 2));
    if (d <= best) {
      best = d;
      nearest = p;
    }
  }
  return nearest;
}

/// What the map's conversation is asked, started for the author to finish:
/// the place sheet's presses and the panel's quick starts.
abstract final class MapAsks {
  static String rename(String place) => 'Rename $place to ';
  static String recast(String place) => '$place is a ';
  static String move(String place) => 'Move $place ';
  static String remove(String place) => 'Take $place off the map.';
  static const add = 'Add ';
  static const renameAny = 'Rename ';
  static const look = 'Draw it again in a different look: ';
}
