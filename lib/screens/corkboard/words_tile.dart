import 'package:flutter/material.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/wires.dart';
import '../../ds/tokens.dart';
import 'lit_mark.dart';

/// Words on the board, in no box: a note beside its lit dot, or an idea with
/// branches as a title over a lit bar carrying how many. The mark wears the
/// block's colour and shows when it is picked.
class WordsTile extends StatelessWidget {
  const WordsTile({
    super.key,
    required this.face,
    required this.role,
    required this.branches,
    required this.color,
    required this.width,
    required this.height,
    required this.picked,
    required this.grounded,
  });
  final BlockFace face;
  final WordsRole role;
  final int branches;
  final Color color;
  final double width;
  final double height;
  final bool picked;

  /// Clears the ground under the words, so they read over a wire or a picture
  /// they lie across.
  final bool grounded;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Stack(clipBehavior: Clip.none, children: role == WordsRole.note ? _note() : _idea()),
  );

  Widget _ground({required double left, required double bottom}) => Positioned(
    left: left,
    top: 0,
    right: 0,
    bottom: bottom,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: picked ? Color.alphaBlend(Ds.veil, Ds.void_) : (grounded ? Ds.void_ : null),
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
    ),
  );

  List<Widget> _note() {
    final dot = noteDot(face);
    const r = BlockLook.dotRadius;
    final label = face.label;
    final empty = face.words.isEmpty;
    final ink = empty || face.missing ? Ds.low : (face.long ? Ds.soft : Ds.ink);
    return [
      _ground(left: BlockLook.dotX * 2, bottom: 0),
      Positioned(
        left: dot.dx - r,
        top: dot.dy - r,
        child: LitMark(color: color, width: r * 2, height: r * 2, picked: picked),
      ),
      if (label.isNotEmpty)
        Positioned(
          left: BlockLook.noteLeft,
          right: BlockLook.noteRight,
          top: BlockLook.notePadY,
          child: Text(
            label.toUpperCase(),
            semanticsLabel: label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BlockLook.label(color),
          ),
        ),
      Positioned(
        left: BlockLook.noteLeft,
        right: BlockLook.noteRight,
        top: BlockLook.notePadY + (label.isEmpty ? 0 : BlockLook.labelHeight),
        child: Text(
          empty ? 'Write an idea' : face.words,
          maxLines: face.long ? BlockLook.longLines : null,
          overflow: face.long ? TextOverflow.ellipsis : null,
          style: BlockLook.note(ink),
        ),
      ),
    ];
  }

  List<Widget> _idea() {
    const barTop = BlockLook.barBottom + BlockLook.bar;
    final empty = face.words.isEmpty;
    return [
      _ground(left: 0, bottom: barTop + BlockLook.stemGap),
      Positioned(
        left: width / 2 - 0.5,
        bottom: barTop + BlockLook.stemGap,
        child: Container(width: 1, height: BlockLook.stem, color: color.withValues(alpha: 0.55)),
      ),
      Positioned(
        left: 0,
        bottom: BlockLook.barBottom,
        child: LitMark(
          color: color,
          width: width,
          height: BlockLook.bar,
          picked: picked,
          child: Text('$branches', semanticsLabel: '$branches branches', style: BlockLook.count),
        ),
      ),
      Positioned(
        left: BlockLook.ideaPadX,
        right: BlockLook.ideaPadX,
        top: BlockLook.ideaPadY,
        child: Text(
          !empty ? face.words : (face.title.isEmpty ? 'Write an idea' : face.title),
          textAlign: TextAlign.center,
          maxLines: empty ? 1 : null,
          overflow: empty ? TextOverflow.ellipsis : null,
          style: BlockLook.idea(role, color: empty ? Ds.low : Ds.hi),
        ),
      ),
    ];
  }
}
