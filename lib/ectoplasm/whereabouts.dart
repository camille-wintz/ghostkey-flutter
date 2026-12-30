import '../server/dto/maps.dart';

// Who is where on one map — the desk's `whereabouts.ts`, ported rule for
// rule. The server says where each character is as one of the book's places
// and what holds each place; this finds them among the map's. A map rarely
// draws a landmark, so a stop climbs: the hospital, else the city it is in,
// else the country around that — a place the map marks first, then a land
// it letters. Pure.

/// Somewhere on the map a character can stand.
typedef MapSpot = ({String id, String name, double x, double y});

class PlacedGroup {
  PlacedGroup(this.place);
  final MapSpot place;

  /// Who the chapter leaves there.
  final List<String> names = [];
}

/// Someone whose place the map doesn't hold, and where they are in the book's
/// words.
typedef OffMap = ({String name, String place});

/// One character's way across the map through a run of chapters.
typedef Trail = ({String name, List<MapSpot> places});

class ChapterPositions {
  const ChapterPositions({required this.placed, required this.offMap, required this.trails});
  final List<PlacedGroup> placed;
  final List<OffMap> offMap;

  /// Who moved between two or more of the map's places over a range; empty
  /// for one chapter.
  final List<Trail> trails;
}

final _marks = RegExp(r'[̀-ͯ]');
final _article = RegExp(r"^(the|la|le|les|l')\s*");
final _space = RegExp(r'\s+');
final _wordSplit = RegExp(r"[^\p{L}\p{N}']+", unicode: true);
final _possessive = RegExp(r"'s?$");

const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
};

/// Case, accents and a leading article set aside: "the Moors" is "moors".
String folded(String name) {
  final lower = name.toLowerCase().replaceAll(_marks, '');
  final plain = StringBuffer();
  for (final ch in lower.split('')) {
    plain.write(_accents[ch] ?? ch);
  }
  return plain.toString().replaceAll(RegExp('[‘’]'), "'").replaceFirst(_article, '').replaceAll(_space, ' ').trim();
}

/// A name's words, a possessive set aside: "the Watcher's temple" and "the
/// temple of the Watcher" both hold "watcher".
Set<String> _wordsOf(String name) =>
    folded(name)
        .split(_wordSplit)
        .map((w) => w.replaceFirst(_possessive, '').replaceFirst(RegExp("^'"), ''))
        .where((w) => w.isNotEmpty)
        .toSet();

/// The map's spot for a name: the same name first, then one whose words hold
/// the other's whole ("Castle Rock" for "Rock").
MapSpot? findOnMap(List<MapSpot> spots, String? name) {
  if (name == null) return null;
  final want = folded(name);
  if (want.isEmpty) return null;
  for (final s in spots) {
    if (folded(s.name) == want) return s;
  }
  final wanted = _wordsOf(name);
  bool contains(Set<String> outer, Set<String> inner) => inner.isNotEmpty && inner.every(outer.contains);
  for (final s in spots) {
    final words = _wordsOf(s.name);
    if (contains(wanted, words) || contains(words, wanted)) return s;
  }
  return null;
}

/// The map's places and the lands it letters, as spots. A sea is nowhere to
/// stand.
({List<MapSpot> places, List<MapSpot> regions}) spotsOf(MapDrawing drawing) => (
  places: [for (final p in drawing.places) (id: p.id, name: p.name, x: p.x, y: p.y)],
  regions: [
    for (final l in drawing.labels)
      if (l.kind != 'sea') (id: 'label:${l.text}', name: l.text, x: l.x, y: l.y),
  ],
);

/// A stop and everything around it, smallest first.
List<String> _climb(PlaceStop stop, Map<String, String?> withinOf) {
  final names = [stop.place];
  for (var next = stop.within ?? withinOf[stop.place]; next != null && !names.contains(next); next = withinOf[next]) {
    names.add(next);
  }
  return names;
}

/// Where a stop falls on the map, climbing to what holds it.
MapSpot? spotFor(({List<MapSpot> places, List<MapSpot> regions}) spots, PlaceStop stop, Map<String, String?> withinOf) {
  final names = _climb(stop, withinOf);
  for (final name in names) {
    final place = findOnMap(spots.places, name);
    if (place != null) return place;
  }
  for (final name in names) {
    final region = findOnMap(spots.regions, name);
    if (region != null) return region;
  }
  return null;
}

String _bookWords(PlaceStop stop) => stop.within == null ? stop.place : '${stop.place}, ${stop.within}';

List<PlacedGroup> _sorted(Iterable<PlacedGroup> groups) =>
    groups.toList()..sort((a, b) => b.names.length.compareTo(a.names.length));

/// Where one chapter leaves each of its characters on this map.
ChapterPositions positionsOn(MapDrawing drawing, List<CharacterWhereabouts> people, Map<String, String?> withinOf) {
  final spots = spotsOf(drawing);
  final groups = <String, PlacedGroup>{};
  final offMap = <OffMap>[];
  for (final person in people) {
    if (person.stops.isEmpty) continue;
    final end = person.stops.last;
    final place = spotFor(spots, end, withinOf);
    if (place == null) {
      offMap.add((name: person.name, place: _bookWords(end)));
      continue;
    }
    groups.putIfAbsent(place.id, () => PlacedGroup(place)).names.add(person.name);
  }
  return ChapterPositions(placed: _sorted(groups.values), offMap: offMap, trails: const []);
}

/// Where a run of chapters leaves each of its characters, and the way each
/// took. Someone the last chapters don't mention stays where the range last
/// saw them. A chapter not read yet is null.
ChapterPositions positionsAcross(
  MapDrawing drawing,
  List<List<CharacterWhereabouts>?> chapters,
  Map<String, String?> withinOf,
) {
  final spots = spotsOf(drawing);
  final seen = <String, ({PlaceStop last, MapSpot? lastPlace, List<MapSpot> places})>{};
  for (final people in chapters) {
    for (final person in people ?? const <CharacterWhereabouts>[]) {
      for (final stop in person.stops) {
        final place = spotFor(spots, stop, withinOf);
        final places = seen[person.name]?.places ?? <MapSpot>[];
        if (place != null && (places.isEmpty || places.last.id != place.id)) places.add(place);
        seen[person.name] = (last: stop, lastPlace: place, places: places);
      }
    }
  }
  final groups = <String, PlacedGroup>{};
  final offMap = <OffMap>[];
  final trails = <Trail>[];
  for (final MapEntry(key: name, value: had) in seen.entries) {
    if (had.places.length > 1) trails.add((name: name, places: had.places));
    final place = had.lastPlace;
    if (place == null) {
      offMap.add((name: name, place: _bookWords(had.last)));
      continue;
    }
    groups.putIfAbsent(place.id, () => PlacedGroup(place)).names.add(name);
  }
  return ChapterPositions(placed: _sorted(groups.values), offMap: offMap, trails: trails);
}

/// Everyone the index names, in a fixed order, so a character keeps one
/// colour from chapter to chapter.
List<String> castOf(PlaceIndex index) {
  final names = <String>{};
  for (final c in index.chapters) {
    for (final p in c.people ?? const <CharacterWhereabouts>[]) {
      names.add(p.name);
    }
  }
  return names.toList()..sort();
}
