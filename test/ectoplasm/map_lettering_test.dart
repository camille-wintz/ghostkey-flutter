import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/maps.dart';
import 'package:ghostkey/ectoplasm/map_lettering.dart';

MapDrawing _drawing({
  bool overlay = true,
  List<MapPlace> places = const [],
  List<MapLine> lines = const [],
  List<MapArea> areas = const [],
}) => MapDrawing(
  width: 1000,
  height: 700,
  overlay: overlay,
  areas: areas,
  lines: lines,
  places: places,
  labels: const [],
);

void main() {
  test('place names open each word but keep the joining words small', () {
    expect(placeNameCase('isle of man'), 'Isle of Man');
    expect(placeNameCase('saint-jean-de-luz'), 'Saint-Jean-de-Luz');
    expect(placeNameCase('the narrows'), 'The Narrows');
  });

  test('a picture with its names painted in gets none laid over it', () {
    final names = letterMap(
      _drawing(
        overlay: false,
        places: [const MapPlace(id: 'a', name: 'Saltmere', kind: 'town', x: 300, y: 300)],
      ),
      0.4,
    );
    expect(names.points, isEmpty);
  });

  test('a name never runs off the east edge', () {
    final names = letterMap(
      _drawing(
        places: [
          const MapPlace(id: 'a', name: 'West', kind: 'town', x: 200, y: 300),
          const MapPlace(id: 'b', name: 'East', kind: 'town', x: 950, y: 300),
        ],
      ),
      0.4,
    );
    final west = names.points.firstWhere((p) => p.text == 'West');
    final east = names.points.firstWhere((p) => p.text == 'East');
    expect(west.anchor, isNot(LabelAnchor.end));
    expect(east.anchor, isNot(LabelAnchor.start));
  });

  test('names are sized for the screen, from half a pixel to the unit up', () {
    final place = [const MapPlace(id: 'a', name: 'Crown', kind: 'capital', x: 300, y: 300)];
    expect(letterMap(_drawing(places: place), 1).points.single.fontSize, 20);
    expect(letterMap(_drawing(places: place), 0.2).points.single.fontSize, 40);
  });

  test('a river shorter than its name goes unnamed, a long one reads left to right', () {
    final names = letterMap(
      _drawing(
        lines: [
          const MapLine(kind: 'river', name: 'Short', path: [(100, 100), (120, 100)]),
          const MapLine(kind: 'river', name: 'Long', path: [(800, 400), (200, 400)]),
        ],
      ),
      0.5,
    );
    expect(names.lines.map((l) => l.text), ['Long']);
    expect(names.lines.single.path.first.$1, 200);
  });

  test('a street is lettered along itself like a river, once, and only where its name fits', () {
    final names = letterMap(
      _drawing(
        lines: [
          const MapLine(kind: 'road', name: 'King Road', path: [(0, 0), (900, 0)]),
          const MapLine(kind: 'road', name: 'King Road', path: [(0, 200), (900, 200)]),
          const MapLine(kind: 'road', name: 'Tanner Lane', path: [(100, 100), (150, 100)]),
          const MapLine(kind: 'road', name: null, path: [(0, 300), (900, 300)]),
        ],
      ),
      0.5,
    );
    expect(names.lines.map((l) => l.text), ['King Road']);
  });
}
