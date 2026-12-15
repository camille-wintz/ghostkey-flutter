import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/veil/album/photo_album.dart';
import 'package:ghostkey/server/dto/bible.dart';

BibleEntity _card(List<Map<String, Object?>> images, {String type = 'character'}) =>
    BibleEntity.fromJson({'id': 'e', 'key': 'mara', 'name': 'mara', 'type': type, 'images': images});

Map<String, Object?> _image(String id, int width, int height, {String? chapter}) => {
  'id': id,
  'item_id': 'item-$id',
  'asset_id': 'asset-$id',
  'width': width,
  'height': height,
  'title': 'Mara at the mill $id',
  'caption': '',
  'chapter_id': chapter,
};

Widget _host(BibleEntity entity) => ProviderScope(
  child: MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 380,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            PhotoAlbum(
              projectId: 'p',
              entity: entity,
              seriesId: null,
              chapters: const [],
              looks: '',
              adding: false,
              onAdd: () {},
            ),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('an empty character album invites', (tester) async {
    await tester.pumpWidget(_host(_card(const [])));
    await tester.pump();
    expect(find.text("Mara's album is empty"), findsOneWidget);
    expect(find.text('The first picture goes here.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an album lays out two pages at a time and turns', (tester) async {
    final images = [
      _image('a', 1600, 900),
      _image('b', 800, 1200),
      _image('c', 1000, 1000),
      _image('d', 1600, 900),
      _image('e', 800, 1200),
    ];
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(_card(images)));
    await tester.pump();
    expect(find.text('5 pictures'), findsOneWidget);
    expect(find.text('Pages 1 and 2 of 6'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next pages'));
    await tester.pump();
    expect(find.text('Pages 3 and 4 of 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a place with no pictures has no album', (tester) async {
    await tester.pumpWidget(_host(_card(const [], type: 'place')));
    expect(find.text('Photo album'), findsNothing);
  });
}
