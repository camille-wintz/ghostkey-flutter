import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/ectoplasm/map_lettering.dart';
import 'package:ghostkey/ectoplasm/stays.dart';
import 'package:ghostkey/screens/ectoplasm/chapter_slider.dart';
import 'package:ghostkey/server/dto/maps.dart';

const _harbour = MapPlace(id: '1', name: 'Harbour', kind: 'city', x: 300, y: 300);
const _keep = MapPlace(id: '2', name: 'Keep', kind: 'fort', x: 700, y: 900);
const _drawing = MapDrawing(
  width: 1000,
  height: 1400,
  overlay: true,
  areas: [],
  lines: [],
  places: [_harbour, _keep],
  labels: [],
);

PlaceIndex _index(List<String> where) => PlaceIndex(
  withinOf: const {},
  ways: const [],
  chapters: [
    for (final (i, place) in where.indexed)
      ChapterWhereabouts(
        chapter: '$i.md',
        docId: '$i',
        people: [
          CharacterWhereabouts(name: 'Mara', stops: [(place: place, within: null)]),
        ],
      ),
  ],
);

void main() {
  test('one person’s chapters are cut into stays, and a return is listed at its place', () {
    final stays = staysOf(_drawing, _index(['Harbour', 'Harbour', 'Keep', 'Harbour']), 'Mara', first: 0, last: 3);
    expect([for (final s in stays) s.spot.name], ['Harbour', 'Keep', 'Harbour']);
    expect(chaptersAt(stays, _harbour.id), '1–2, 4');
  });

  test('a name moves out from under what stands on the map', () {
    double left(MapNames names) => names.points.firstWhere((p) => p.text == 'Harbour').x;
    final bare = letterMap(_drawing, 0.4, least: 0.3);
    final pinned = letterMap(
      _drawing,
      0.4,
      least: 0.3,
      standing: const [(at: (300, 300), box: Rect.fromLTRB(-11, -2, 11, 29))],
    );
    expect((left(pinned), pinned.points.first.y), isNot((left(bare), bare.points.first.y)));
  });

  testWidgets('a press on a range moves its nearer end', (t) async {
    final moved = <String, int>{};
    await t.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 322,
            child: ChapterSlider(
              count: 11,
              at: 2,
              until: 8,
              onAt: (i) => moved['at'] = i,
              onUntil: (i) => moved['until'] = i,
            ),
          ),
        ),
      ),
    );
    final box = t.getRect(find.byType(ChapterSlider));
    await t.tapAt(box.centerLeft + const Offset(11 + 270, 0));
    expect(moved, {'until': 9});
  });
}
