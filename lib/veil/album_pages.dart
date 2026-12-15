import '../server/dto/bible.dart';

// The photo album's pages: which mount each picture wears, how it tilts, and
// which page it lies on. A port of the desk's `album/pages.ts` and
// `album/frames.ts` — keep the two in step.

enum PrintShape { tall, square, wide }

/// A box in percent of a mount's paper.
typedef AlbumBox = ({double left, double top, double width, double height});

/// A taped paper mount. [window] is where the picture shows, [cover] where
/// the frame's drawing lies, which runs past the paper because the tape does.
class AlbumFrame {
  const AlbumFrame({required this.asset, required this.ratio, required this.window, required this.cover, this.strip});

  /// The frame's drawing, an SVG asset.
  final String asset;

  /// The paper's width over its height.
  final double ratio;
  final AlbumBox window;
  final AlbumBox cover;

  /// The height of a polaroid's white strip, which carries the caption.
  final double? strip;
}

const _art = 'assets/album';

/// Two mounts a shape, so neighbours don't match.
const Map<PrintShape, List<AlbumFrame>> _frames = {
  PrintShape.tall: [
    AlbumFrame(
      asset: '$_art/tall.svg',
      ratio: 0.6287,
      window: (left: 5.95, top: 3.72, width: 88.11, height: 92.82),
      cover: (left: -11.32, top: -7.98, width: 123.97, height: 115.62),
    ),
    AlbumFrame(
      asset: '$_art/tall-high.svg',
      ratio: 0.6264,
      window: (left: 5.95, top: 3.72, width: 88.11, height: 92.82),
      cover: (left: -11.36, top: -8.01, width: 124.07, height: 115.68),
    ),
  ],
  PrintShape.square: [
    AlbumFrame(
      asset: '$_art/polaroid.svg',
      ratio: 0.849,
      window: (left: 6.62, top: 5.62, width: 86.75, height: 73.65),
      cover: (left: -0.64, top: -11.22, width: 101.28, height: 111.76),
      strip: 20.73,
    ),
    AlbumFrame(
      asset: '$_art/square.svg',
      ratio: 1,
      window: (left: 6.63, top: 6.62, width: 86.75, height: 86.75),
      cover: (left: -0.61, top: -8.73, width: 101.23, height: 109.34),
    ),
  ],
  PrintShape.wide: [
    AlbumFrame(
      asset: '$_art/polaroid-wide.svg',
      ratio: 1.3059,
      window: (left: 4.31, top: 5.62, width: 91.39, height: 73.63),
      cover: (left: -0.4, top: -9.33, width: 100.8, height: 109.85),
      strip: 20.75,
    ),
    AlbumFrame(
      asset: '$_art/wide.svg',
      ratio: 1.5386,
      window: (left: 4.31, top: 6.63, width: 91.39, height: 86.75),
      cover: (left: -8.16, top: -10.25, width: 116.32, height: 110.79),
    ),
  ],
};

/// The mount the empty place in the album wears.
final AlbumFrame slotFrame = _frames[PrintShape.wide]![1];

AlbumFrame frameFor(PrintShape shape, int nth) => _frames[shape]![nth % 2];

/// The shape a picture is mounted as. One whose size nobody knows is square.
PrintShape shapeOf(int? width, int? height) {
  if (width == null || height == null || width == 0 || height == 0) return PrintShape.square;
  final ratio = width / height;
  return ratio < 0.9
      ? PrintShape.tall
      : ratio > 1.12
      ? PrintShape.wide
      : PrintShape.square;
}

PrintShape shapeOfMoment(MomentShape shape) => switch (shape) {
  MomentShape.portrait => PrintShape.tall,
  MomentShape.square => PrintShape.square,
  MomentShape.landscape => PrintShape.wide,
};

/// A picture being drawn for the album: its place is held while it develops.
class PendingPrint {
  const PendingPrint({required this.caption, required this.shape});
  final String caption;
  final PrintShape shape;
}

class AlbumPrint {
  const AlbumPrint({
    required this.key,
    required this.image,
    required this.shape,
    required this.frame,
    required this.tilt,
    required this.caption,
  });
  final String key;

  /// Null while it is still being drawn.
  final EntityImage? image;
  final PrintShape shape;
  final AlbumFrame frame;

  /// Degrees.
  final double tilt;
  final String caption;
}

class AlbumPage {
  AlbumPage(this.prints);
  final List<AlbumPrint> prints;

  /// The empty place for the next picture is on this page.
  bool slot = false;

  bool get blank => prints.isEmpty && !slot;
}

const _tilts = [-1.2, 0.9, -0.7, 1.3, -1.0];

final _cameraName = RegExp(
  r'^(img|dsc\w?|pxl|image|photo|picture|screen ?shot|unnamed|untitled|download|chatgpt image|whatsapp image)\b',
  caseSensitive: false,
);
final _twoLetters = RegExp(r'\p{L}{2,}', unicode: true);
final _numbered = RegExp(r'^\S*\d{4,}\S*$');

/// What to write under a picture: its title, unless that is only the name a
/// camera or a browser gave the file.
String captionOf(String title) {
  final t = title.trim();
  final isFileName = _cameraName.hasMatch(t) || !_twoLetters.hasMatch(t) || _numbered.hasMatch(t);
  return isFileName ? '' : t;
}

/// The pictures in their mounts, in the author's order.
List<AlbumPrint> mountPrints(List<EntityImage> images, PendingPrint? pending) {
  final seen = {for (final s in PrintShape.values) s: 0};
  AlbumPrint mount(String key, EntityImage? image, PrintShape shape, String caption, int index) {
    final nth = seen[shape]!;
    seen[shape] = nth + 1;
    return AlbumPrint(
      key: key,
      image: image,
      shape: shape,
      caption: caption,
      frame: frameFor(shape, nth),
      tilt: _tilts[index % _tilts.length],
    );
  }

  final prints = [
    for (final (i, image) in images.indexed)
      mount(image.id, image, shapeOf(image.width, image.height), captionOf(image.title), i),
  ];
  if (pending != null) prints.add(mount('pending', null, pending.shape, pending.caption, prints.length));
  return prints;
}

/// Lays the prints out, first page first. A tall one has a page to itself,
/// the others share two to a page, and [withSlot] puts an empty place after
/// the last one. Always an even number of pages: a book opens on two.
List<AlbumPage> layPages(List<AlbumPrint> prints, {required bool withSlot}) {
  final pages = <AlbumPage>[];
  bool hasRoom(AlbumPage? page) => page != null && page.prints.length == 1 && page.prints[0].shape != PrintShape.tall;

  for (final print in prints) {
    final last = pages.lastOrNull;
    if (print.shape != PrintShape.tall && hasRoom(last)) {
      last!.prints.add(print);
    } else {
      pages.add(AlbumPage([print]));
    }
  }
  if (withSlot) {
    final last = pages.lastOrNull;
    if (hasRoom(last)) {
      last!.slot = true;
    } else {
      pages.add(AlbumPage([])..slot = true);
    }
  }
  if (pages.length.isOdd) pages.add(AlbumPage([]));
  return pages;
}

/// The spread (two pages, from 0) the print keyed [key] lies on; null when
/// it is on none.
int? spreadOf(List<AlbumPage> pages, String key) {
  final i = pages.indexWhere((page) => page.prints.any((p) => p.key == key));
  return i < 0 ? null : i ~/ 2;
}
