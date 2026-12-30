import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/maps.dart';
import 'package:ghostkey/ectoplasm/map_places.dart';

void main() {
  const places = [
    MapPlace(id: 'a', name: 'Brennock', kind: 'town', x: 100, y: 100),
    MapPlace(id: 'b', name: 'Saltmere', kind: 'port', x: 130, y: 100),
  ];

  group('placeAt', () {
    test('a press on a place is that place', () => expect(placeAt(places, (101, 99))?.id, 'a'));
    test('between two, the nearer', () => expect(placeAt(places, (120, 100))?.id, 'b'));
    test('a press on open ground is on none', () => expect(placeAt(places, (300, 300)), isNull));
  });

  test('a sketch check reads its turn, its kind and what it leaves out', () {
    final check = MapSketchCheck.fromJson({
      'sketch_item_id': 's1',
      'turned': 90,
      'finished': false,
      'missing': [
        {'name': 'Saltmere', 'hint': 'Two days down the coast'},
        {'name': 'Gull Head', 'hint': null},
      ],
    });
    expect(check.sketchItemId, 's1');
    expect(check.turned, 90);
    expect(check.finished, isFalse);
    expect(check.missing.map((m) => m.name), ['Saltmere', 'Gull Head']);
    expect(check.missing.last.hint, isNull);
  });
}
