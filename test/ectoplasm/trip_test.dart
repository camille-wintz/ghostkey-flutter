import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/maps.dart';
import 'package:ghostkey/ectoplasm/trip_draft.dart';
import 'package:ghostkey/ectoplasm/trip_words.dart';

void main() {
  const places = [
    MapPlace(id: 'a', name: 'Gartley', kind: 'village', x: 100, y: 100),
    MapPlace(id: 'b', name: 'Pierside', kind: 'port', x: 400, y: 200),
  ];

  test('a dot on a place is that place; elsewhere it is named for the nearest', () {
    expect(tripEndAt(places, (108, 104)), (name: 'Gartley', at: null));
    expect(tripEndAt(places, (380.04, 260.0)), (name: 'Near Pierside', at: (380.0, 260.0)));
  });

  test('a draft asks only with two different ends', () {
    expect(const TripDraftState(from: (name: 'Gartley', at: null)).ask, isNull);
    expect(const TripDraftState(from: (name: 'Gartley', at: null), to: (name: 'Gartley', at: null)).ask, isNull);
    final ask = const TripDraftState(
      from: (name: 'Gartley', at: null),
      to: (name: 'Near Pierside', at: (1, 2)),
      how: ' barge ',
    ).ask;
    expect(ask, (from: 'Gartley', to: 'Near Pierside', how: 'barge', fromAt: null, toAt: (1.0, 2.0)));
  });

  test('durations read as people say them', () {
    expect(durationWords(0, 0), 'No time at all');
    expect(durationWords(0.2, 4.6), '5 hours');
    expect(durationWords(0.0226, 0.181), '10 minutes');
    expect(durationWords(0.0157, 0.1256), '8 minutes');
    expect(durationWords(0.1, 0.8), '50 minutes');
    expect(durationWords(0.12, 0.96), '1 hour');
    expect(durationWords(0.0001, 0.001), '1 minute');
    expect(durationWords(1.2, 0), '1 day');
    expect(durationWords(2.3, 0), '2½ days');
    expect(durationWords(16.4, 0), '16½ days');
    expect(durationWords(31.4, 0), '31 days');
  });

  test('distances are whole and grouped, finer on a town map', () {
    expect(distanceWords(0.79, MapUnit.km), '790 m');
    expect(distanceWords(2.54, MapUnit.km), '2.5 km');
    expect(distanceWords(0.5, MapUnit.mi), '0.5 miles');
    expect(distanceWords(9.97, MapUnit.km), '10 km');
    expect(distanceWords(1260.4, MapUnit.km), '1,260 km');
    expect(distanceWords(1, MapUnit.league), '1 league');
    expect(distanceWords(31, MapUnit.mi), '31 miles');
    expect(legWords('forest', '12 km'), '12 km through forest');
    expect(legWords('plain', '3 miles'), '3 miles over open country');
  });
}
