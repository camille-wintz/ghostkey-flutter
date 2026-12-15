import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/veil/album.dart';
import 'package:ghostkey/veil/album_pages.dart';

EntityImage _image(String id, {int? width, int? height, String title = 'A quiet moment'}) =>
    EntityImage(id: id, itemId: 'item-$id', assetId: 'asset-$id', width: width, height: height, title: title);

EntityImage _wide(String id) => _image(id, width: 1600, height: 900);
EntityImage _tall(String id) => _image(id, width: 800, height: 1200);
EntityImage _square(String id) => _image(id, width: 1000, height: 1000);

List<List<String>> _keys(List<AlbumPage> pages) => [
  for (final p in pages) [for (final print in p.prints) print.key, if (p.slot) 'slot'],
];

void main() {
  group('shapeOf', () {
    test('cuts at 0.9 and 1.12, and an unknown size is square', () {
      expect(shapeOf(800, 1000), PrintShape.tall);
      expect(shapeOf(1000, 1000), PrintShape.square);
      expect(shapeOf(1120, 1000), PrintShape.square);
      expect(shapeOf(1200, 1000), PrintShape.wide);
      expect(shapeOf(null, 1000), PrintShape.square);
      expect(shapeOf(0, 0), PrintShape.square);
    });
  });

  group('captionOf', () {
    test('keeps a written title and drops a file name', () {
      expect(captionOf('  Mara at the mill '), 'Mara at the mill');
      expect(captionOf('IMG_2024'), '');
      expect(captionOf('PXL_20240101_123456'), '');
      expect(captionOf('Screenshot 2024-01-01'), '');
      expect(captionOf('20240101'), '');
      expect(captionOf('a1'), '');
      expect(captionOf('Été à Brest'), 'Été à Brest');
    });
  });

  group('mountPrints', () {
    test('alternates the two mounts of a shape and tilts in turn', () {
      final prints = mountPrints([_wide('a'), _square('b'), _wide('c')], null);
      expect(prints.map((p) => p.frame.asset), [
        'assets/album/polaroid-wide.svg',
        'assets/album/polaroid.svg',
        'assets/album/wide.svg',
      ]);
      expect(prints.map((p) => p.tilt), [-1.2, 0.9, -0.7]);
    });

    test('holds the place of a picture being drawn at the end', () {
      final prints = mountPrints([_wide('a')], const PendingPrint(caption: 'At the well', shape: PrintShape.tall));
      expect(prints.last.key, 'pending');
      expect(prints.last.image, isNull);
      expect(prints.last.caption, 'At the well');
      expect(prints.last.shape, PrintShape.tall);
    });
  });

  group('layPages', () {
    test('an empty album opens on the slot and a blank facing page', () {
      final pages = layPages(const [], withSlot: true);
      expect(_keys(pages), [
        ['slot'],
        <String>[],
      ]);
      expect(pages[1].blank, isTrue);
    });

    test('a tall print has a page to itself, the others share two to a page', () {
      final prints = mountPrints([_wide('a'), _tall('b'), _square('c'), _wide('d'), _wide('e')], null);
      expect(_keys(layPages(prints, withSlot: false)), [
        ['a'],
        ['b'],
        ['c', 'd'],
        ['e'],
      ]);
    });

    test('the slot shares the last page when there is room, else takes its own', () {
      expect(_keys(layPages(mountPrints([_wide('a')], null), withSlot: true)), [
        ['a', 'slot'],
        <String>[],
      ]);
      expect(_keys(layPages(mountPrints([_tall('a')], null), withSlot: true)), [
        ['a'],
        ['slot'],
      ]);
      expect(_keys(layPages(mountPrints([_wide('a'), _wide('b')], null), withSlot: true)), [
        ['a', 'b'],
        ['slot'],
      ]);
    });

    test('always an even number of pages', () {
      for (var n = 0; n < 9; n++) {
        final prints = mountPrints([for (var i = 0; i < n; i++) i.isEven ? _wide('$i') : _tall('$i')], null);
        expect(layPages(prints, withSlot: n.isEven).length.isEven, isTrue, reason: '$n prints');
      }
    });

    test('spreadOf finds the two pages a print lies on', () {
      final pages = layPages(mountPrints([_tall('a'), _tall('b'), _tall('c')], null), withSlot: false);
      expect(spreadOf(pages, 'a'), 0);
      expect(spreadOf(pages, 'c'), 1);
      expect(spreadOf(pages, 'zzz'), isNull);
    });
  });

  group('own words', () {
    test('a long line is cut at a word for the caption', () {
      final words = 'She runs down the hill to the river where the boats are burning in the night';
      final caption = shortCaption(words);
      expect(caption.endsWith('…'), isTrue);
      expect(caption.length, lessThanOrEqualTo(61));
      expect(shortCaption('Short'), 'Short');
    });

    test('the looks go along, since the model knows nobody by name', () {
      final draw = ChapterDraw.ofWords('At the well', name: 'Mara', looks: 'Tall, red coat.', chapterId: 'c1');
      expect(draw.scene, 'At the well\n\nWhat Mara looks like: Tall, red coat.');
      expect(ChapterDraw.ofWords('At the well', name: 'Mara', looks: ' ', chapterId: 'c1').scene, 'At the well');
    });
  });

  test('EntityImage reads the chapter it was drawn from', () {
    final image = EntityImage.fromJson({
      'id': 'g',
      'item_id': 'i',
      'asset_id': 'a',
      'title': 't',
      'caption': '',
      'chapter_id': 'ch-1',
    });
    expect(image.chapterId, 'ch-1');
    expect(EntityImage.fromJson({'id': 'g', 'item_id': 'i', 'asset_id': 'a', 'chapter_id': null}).chapterId, isNull);
  });
}
