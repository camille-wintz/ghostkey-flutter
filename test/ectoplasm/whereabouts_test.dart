import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/maps.dart';
import 'package:ghostkey/ectoplasm/whereabouts.dart';

MapDrawing _drawing() => const MapDrawing(
  width: 1000,
  height: 700,
  overlay: true,
  areas: [],
  lines: [],
  places: [
    MapPlace(id: 'p1', name: 'Gartley', kind: 'village', x: 100, y: 100),
    MapPlace(id: 'p2', name: 'Pierside', kind: 'port', x: 400, y: 200),
    MapPlace(id: 'p3', name: 'Castle Rock', kind: 'fort', x: 700, y: 300),
  ],
  labels: [
    MapLabel(kind: 'region', text: 'The Marshes', x: 200, y: 500),
    MapLabel(kind: 'sea', text: 'North Sea', x: 900, y: 100),
  ],
);

CharacterWhereabouts _at(String name, List<PlaceStop> stops) => CharacterWhereabouts(name: name, stops: stops);

void main() {
  test('folded sets aside case, accents and a leading article', () {
    expect(folded('The Moors'), 'moors');
    expect(folded('Évreux'), 'evreux');
    expect(folded("l'Abbaye"), 'abbaye');
  });

  test('findOnMap takes the same name, then one whose words hold the other', () {
    final spots = spotsOf(_drawing()).places;
    expect(findOnMap(spots, 'the gartley')?.id, 'p1');
    expect(findOnMap(spots, 'Rock')?.id, 'p3');
    expect(findOnMap(spots, 'London'), isNull);
  });

  test('a landmark climbs to the place the map draws, else to a land it letters', () {
    final within = {'the rectory': 'Gartley', 'Gartley': 'Essex', 'Hoo farm': 'Marshes', 'Marshes': null};
    final positions = positionsOn(_drawing(), [
      _at('Elinor', [(place: 'Pierside', within: null)]),
      _at('Ashcombe', [(place: 'the rectory', within: null)]),
      _at('Tom', [(place: 'Gartley', within: null), (place: 'Pierside', within: null)]),
      _at('Hollis', [(place: 'Hoo farm', within: null)]),
      _at('Lechmere', [(place: 'Mayfair', within: 'London')]),
    ], within);
    expect(positions.placed.first.place.id, 'p2');
    expect(positions.placed.first.names, ['Elinor', 'Tom']);
    expect(positions.placed.map((g) => g.place.name), containsAll(['Gartley', 'The Marshes']));
    expect(positions.offMap.single, (name: 'Lechmere', place: 'Mayfair, London'));
    expect(positions.trails, isEmpty);
  });

  test('a range leaves people where it last saw them and draws who moved', () {
    final positions = positionsAcross(_drawing(), [
      [
        _at('Tom', [(place: 'Gartley', within: null)]),
        _at('Pell', [(place: 'Castle Rock', within: null)]),
      ],
      null,
      [
        _at('Tom', [(place: 'Pierside', within: null)]),
      ],
    ], const {});
    expect(positions.trails.single.name, 'Tom');
    expect(positions.trails.single.places.map((p) => p.id), ['p1', 'p2']);
    expect(
      {for (final g in positions.placed) g.place.id: g.names},
      {
        'p2': ['Tom'],
        'p3': ['Pell'],
      },
    );
  });
}
