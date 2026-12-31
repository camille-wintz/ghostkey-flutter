import 'package:flutter/painting.dart';

import '../ds/tokens.dart';
import '../server/dto/corkboard.dart';
import '../server/dto/media.dart';
import '../veil/providers.dart' show seriesAssetUrl;
import 'board_math.dart';

/// What a block is drawn as: words on the bare ground, a picture filling its
/// block, or a framed card (a link, a clip, a sound).
enum FaceKind { words, picture, framed }

/// How a block of words is drawn: a [note] beside its dot, an [idea] (it has
/// branches) over its bar, the [root] every branch grows from, larger. The
/// desk's `WordsRole`.
enum WordsRole { note, idea, root }

/// What a block shows — a note, a library text or a picture — read the same
/// way whichever it is. The desk's `CorkFace`.
class BlockFace {
  const BlockFace({
    required this.title,
    required this.body,
    this.kind = FaceKind.words,
    this.long = false,
    this.source,
    this.imageUrl,
    this.aspect,
    this.missing = false,
  });

  /// A library item's name; empty for a note.
  final String title;
  final String body;
  final FaceKind kind;

  /// A long library text: cut at a few lines, and always a note — it is read,
  /// not branched from.
  final bool long;

  /// The page a research note's words end on, "(Mob Museum)", where the
  /// board's research has it.
  final ResearchSource? source;
  final String? imageUrl;

  /// Width over height, for a picture whose size is known.
  final double? aspect;

  /// A library item the series no longer holds.
  final bool missing;

  bool get isPicture => kind == FaceKind.picture;

  /// The small line over a note's words: its source's name, or the library
  /// text's own.
  String get label => source?.site ?? title;

  /// The words, with the source they end on cut off.
  String get words => (source == null ? body : body.replaceFirst(_sourceTail, '')).trim();
}

final _sourceTail = RegExp(r'\s*\(([^()]+)\)\s*$');

/// The run's source a note names at its end, matched by site or host. Brackets
/// that name none of them are the author's own words. The desk's `noteSource`.
ResearchSource? _sourceOf(String text, ResearchRun? run) {
  if (run == null) return null;
  final named = _sourceTail.firstMatch(text)?.group(1)?.trim().toLowerCase();
  if (named == null || named.isEmpty) return null;
  return run.sources.where((s) => s.site.toLowerCase() == named || s.host.toLowerCase() == named).firstOrNull;
}

/// The desk's `isLongText` threshold.
const _longChars = 400;

BlockFace faceOf(BoardBlock block, Map<String, MediaItem> items, {ResearchRun? run}) {
  if (block.isNote) return BlockFace(title: '', body: block.note!, source: _sourceOf(block.note!, run));
  final item = items[block.itemId];
  if (item == null) return const BlockFace(title: '', body: 'Not in the library any more', missing: true);
  if (item.isImage) {
    final w = item.width, h = item.height;
    return BlockFace(
      title: item.title,
      body: '',
      kind: FaceKind.picture,
      imageUrl: seriesAssetUrl(item.seriesId, item.thumbAssetId),
      aspect: w != null && h != null && h > 0 ? w / h : null,
    );
  }
  final text = item.kind == 'text';
  return BlockFace(
    title: item.title,
    body: item.body,
    kind: text ? FaceKind.words : FaceKind.framed,
    long: text && item.bodyChars > _longChars,
  );
}

/// The colour a block's mark wears: the author's, else the accent.
Color markColor(BoardBlock block) => block.tint == null ? Ds.accent : Ds.track(block.tint! - 1);

WordsRole roleOf(BoardBlock block, BlockFace face, int branches) {
  if (face.long || face.missing || branches == 0) return WordsRole.note;
  return block.plugged == null ? WordsRole.root : WordsRole.idea;
}

/// How a block is set on the board, in world units: `paintCork`'s own numbers,
/// so a board tidied here stands as one tidied on the desk. What is measured
/// is what is drawn.
abstract final class BlockLook {
  // a note: a dot, the words beside it
  static const double noteLeft = 20;
  static const double noteRight = 8;
  static const double notePadY = 8;
  static const double labelHeight = 18;
  static const DsStep _label = DsStep(11, 14);
  static const DsStep _note = DsStep(16, 26);

  /// Where the dot sits down the block: on the first line, or on the label
  /// over it.
  static double dotY({required bool labelled}) => notePadY + (labelled ? _label : _note).lineHeight / 2;
  static const int longLines = 14;
  static const double dotX = 7;
  static const double dotRadius = 6;

  // an idea: a title, a stem, a bar carrying how many branch from it
  static const double ideaPadX = 8;
  static const double ideaPadY = 6;
  static const DsStep _idea = DsStep(19, 24);
  static const DsStep _root = DsStep(26, 32);
  static const double bar = 16;
  static const double barBottom = 9;
  static const double stem = 11;
  static const double stemGap = 3;
  static const double ideaFoot = stemGap + stem + stemGap + bar + barBottom;

  // a framed card: a strip with its name, its words under it
  static const double strip = 28;
  static const double framePad = 12;
  static const int frameLines = 4;

  static TextStyle label(Color color) => DsStyle.ui(_label, color: color, weight: FontWeight.w600);
  static TextStyle note(Color color) => DsStyle.prose(_note, color: color);
  static TextStyle idea(WordsRole role, {Color? color}) =>
      DsStyle.prose(role == WordsRole.root ? _root : _idea, color: color);
  static TextStyle get count => DsStyle.ui(_label, color: Ds.void_, weight: FontWeight.w700);
  static TextStyle get stripName => DsStyle.ui(_label, color: Ds.low, weight: FontWeight.w500);
  static TextStyle get frameWords => DsStyle.ui(DsText.ui, color: Ds.mid);
}

/// The height [text] takes at [width], in whole lines; an empty one still
/// holds a line for what it will say.
double _linesHeight(String text, TextStyle style, double width, {int? maxLines}) {
  final line = style.fontSize! * style.height!;
  if (text.isEmpty) return line;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
  )..layout(maxWidth: width);
  final lines = painter.computeLineMetrics().length;
  painter.dispose();
  return lines * line;
}

/// A block's height at its width — the board never stores one.
double heightOfFace(BlockFace face, double width, WordsRole role) {
  switch (face.kind) {
    case FaceKind.picture:
      return width / (face.aspect ?? 4 / 3);
    case FaceKind.framed:
      if (face.words.isEmpty) return BlockLook.strip;
      final words = _linesHeight(
        face.words,
        BlockLook.frameWords,
        width - BlockLook.framePad * 2,
        maxLines: BlockLook.frameLines,
      );
      return (BlockLook.strip + BlockLook.framePad * 2 + words).ceilToDouble();
    case FaceKind.words when role == WordsRole.note:
      final words = _linesHeight(
        face.words,
        BlockLook.note(Ds.ink),
        width - BlockLook.noteLeft - BlockLook.noteRight,
        maxLines: face.long ? BlockLook.longLines : null,
      );
      final label = face.label.isEmpty ? 0 : BlockLook.labelHeight;
      return (BlockLook.notePadY * 2 + label + words).roundToDouble();
    case FaceKind.words:
      final words = _linesHeight(face.words, BlockLook.idea(role), width - BlockLook.ideaPadX * 2);
      return (BlockLook.ideaPadY + words + BlockLook.ideaFoot).roundToDouble();
  }
}

/// Every block's height, for the tidy, the growing and the wires.
Map<String, double> heightsOf(List<BoardBlock> blocks, Map<String, MediaItem> items, {ResearchRun? run}) {
  final branches = branchCounts(blocks);
  double height(BoardBlock b) {
    final face = faceOf(b, items, run: run);
    return heightOfFace(face, b.width, roleOf(b, face, branches[b.id] ?? 0));
  }

  return {for (final b in blocks) b.id: height(b)};
}
