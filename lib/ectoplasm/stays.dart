import '../server/dto/maps.dart';
import 'whereabouts.dart';

// One person through a run of chapters: where each chapter leaves them, as
// the stretches they spend at each of the map's places. Pure.

/// A stretch of chapters (counted from 1) one person ends at one place. A
/// place only passed through has no chapters of its own.
typedef Stay = ({MapSpot spot, int? first, int? last});

/// [name]'s stays through chapters [first]..[last] (indexes into the book's).
/// A chapter that doesn't mention them leaves them where they were; one that
/// puts them off the map ends the stretch.
List<Stay> staysOf(MapDrawing drawing, PlaceIndex index, String name, {required int first, required int last}) {
  final spots = spotsOf(drawing);
  final stays = <Stay>[];
  MapSpot? here;
  for (var i = first; i <= last && i < index.chapters.length; i++) {
    final person = index.chapters[i].people?.where((p) => p.name == name).firstOrNull;
    final stops = person?.stops ?? const <PlaceStop>[];
    for (final (at, stop) in stops.indexed) {
      here = spotFor(spots, stop, index.withinOf);
      final passing = at < stops.length - 1;
      if (passing && here != null && stays.lastOrNull?.spot.id != here.id) {
        stays.add((spot: here, first: null, last: null));
      }
    }
    if (here == null) continue;
    final before = stays.lastOrNull;
    if (before != null && before.spot.id == here.id) {
      final joined = before.last == null || before.last == i;
      if (joined) {
        stays[stays.length - 1] = (spot: here, first: before.first ?? i + 1, last: i + 1);
      } else {
        stays.add((spot: here, first: i + 1, last: i + 1));
      }
    } else {
      stays.add((spot: here, first: i + 1, last: i + 1));
    }
  }
  return stays;
}

/// The chapters spent at one place over all its stays: "36–56, 68".
String chaptersAt(List<Stay> stays, String spotId) => [
  for (final s in stays)
    if (s.spot.id == spotId && s.first != null) s.first == s.last ? '${s.first}' : '${s.first}–${s.last}',
].join(', ');

/// The line from one place to another: the part of a planned trip that links
/// them, whichever way it was planned, else a straight dotted one, since
/// nothing says how they went.
({List<MapPoint> line, bool dotted}) wayBetween(List<MapTrip> trips, MapSpot a, MapSpot b) {
  for (final trip in trips.reversed) {
    if (trip.result.status != TripStatus.routed) continue;
    for (final f in trip.result.fragments) {
      if (f.line.length < 2) continue;
      final (from, to) = (folded(f.from), folded(f.to));
      if (from == folded(a.name) && to == folded(b.name)) return (line: f.line, dotted: f.jump);
      if (from == folded(b.name) && to == folded(a.name)) return (line: f.line.reversed.toList(), dotted: f.jump);
    }
  }
  return (line: [(a.x, a.y), (b.x, b.y)], dotted: true);
}
