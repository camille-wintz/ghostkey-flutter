import 'package:flutter/painting.dart';

import '../ds/tokens.dart';
import '../server/dto/corkboard.dart';
import '../server/dto/media.dart';
import '../veil/providers.dart' show seriesAssetUrl;

/// What a block shows — a note, a library text or a picture — read the same
/// way whichever it is. The desk's `CorkFace`.
class BlockFace {
  const BlockFace({required this.title, required this.body, this.imageUrl, this.aspect, this.missing = false});

  /// A library text's or a picture's name; empty for a note.
  final String title;
  final String body;
  final String? imageUrl;

  /// Width over height, for a picture whose size is known.
  final double? aspect;

  /// A library item the series no longer holds.
  final bool missing;

  bool get isPicture => imageUrl != null;

  /// The site a research note names at its end — "(Mob Museum)" — which is
  /// how a drawn board's notes say where they came from.
  String? get sourceName {
    final m = RegExp(r'\(([^()]+)\)\s*$').firstMatch(body);
    return m?.group(1)?.trim();
  }

  /// The words with their source cut off the end.
  String get words => sourceName == null ? body : body.substring(0, body.lastIndexOf('(')).trimRight();
}

BlockFace faceOf(BoardBlock block, Map<String, MediaItem> items) {
  if (block.isNote) return BlockFace(title: '', body: block.note!);
  final item = items[block.itemId];
  if (item == null) return const BlockFace(title: '', body: 'Not in the library any more', missing: true);
  if (item.isImage) {
    final w = item.width, h = item.height;
    return BlockFace(
      title: item.title,
      body: '',
      imageUrl: seriesAssetUrl(item.seriesId, item.thumbAssetId),
      aspect: w != null && h != null && h > 0 ? w / h : null,
    );
  }
  return BlockFace(title: item.title, body: item.body);
}

/// How a block's words are set on the board, in world units — one place, so
/// what is measured is what is drawn.
abstract final class BlockLook {
  static const double padX = 14;
  static const double padY = 12;
  static const int maxLines = 8;
  static TextStyle get words => DsStyle.ui(const DsStep(15, 21), color: Ds.ink);
  static TextStyle get title => DsStyle.ui(const DsStep(15, 21), color: Ds.hi, weight: FontWeight.w600);
  static TextStyle get source => DsStyle.ui(DsText.ui, color: Ds.low);
}

double _textHeight(String text, TextStyle style, double width, {int? maxLines}) {
  if (text.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
  )..layout(maxWidth: width);
  final h = painter.height;
  painter.dispose();
  return h;
}

/// A block's height at its width — the board never stores one.
double heightOfFace(BlockFace face, double width) {
  if (face.isPicture) return width / (face.aspect ?? 4 / 3);
  final inner = width - BlockLook.padX * 2;
  var h = BlockLook.padY * 2;
  h += _textHeight(face.title, BlockLook.title, inner, maxLines: 2);
  final words = face.words.isEmpty && face.title.isEmpty ? ' ' : face.words;
  if (face.title.isNotEmpty && words.isNotEmpty) h += 4;
  h += _textHeight(words, BlockLook.words, inner, maxLines: BlockLook.maxLines);
  if (face.sourceName != null) h += 6 + BlockLook.source.fontSize! * BlockLook.source.height!;
  // Glyph metrics round differently from the measure by a pixel at times.
  return h.ceilToDouble() + 1;
}

/// Every block's height, for the tidy, the growing and the wires.
Map<String, double> heightsOf(List<BoardBlock> blocks, Map<String, MediaItem> items) => {
  for (final b in blocks) b.id: heightOfFace(faceOf(b, items), b.width),
};
