import 'dart:math' as math;

import '../server/dto/maps.dart';
import 'whereabouts.dart' show folded;

/// A press this close to a place, in drawing units, is that place — looser
/// than a trip end's, since a fingertip is the whole of the aim here.
const _reach = 60.0;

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

/// The drawing's kind in a word, over the place's name.
String kindWord(String kind) =>
    kind.isEmpty ? 'Place' : '${kind[0].toUpperCase()}${kind.substring(1).replaceAll('_', ' ')}';

/// The series' map of one of its places: a map is of whatever it is named
/// after. Never [except], the one it was asked from.
MapSummary? mapOf(List<MapSummary> maps, String place, {String? except}) {
  final want = folded(place);
  return maps.where((m) => m.id != except && folded(m.name) == want).firstOrNull;
}

/// A chapter's own name, when its file has one beyond its number.
String? chapterName(String filename) {
  final name = filename.replaceFirst(RegExp(r'\.md$', caseSensitive: false), '').trim();
  final bare = RegExp(r'^(chapter|chapitre|ch\.?)?\s*\d+$', caseSensitive: false);
  return name.isEmpty || bare.hasMatch(name) ? null : name;
}
