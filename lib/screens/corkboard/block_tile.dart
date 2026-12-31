import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/block_face.dart';
import '../../ds/tokens.dart';
import 'words_tile.dart';

/// One block as the board draws it: words on the bare ground beside a lit
/// mark, or a picture or a link in its frame. A picked frame wears the accent
/// ring and gives off its light; picked words say it on their mark.
class BlockTile extends StatelessWidget {
  const BlockTile({
    super.key,
    required this.face,
    required this.role,
    required this.branches,
    required this.color,
    required this.width,
    required this.height,
    this.picked = false,
    this.grounded = true,
  });
  final BlockFace face;
  final WordsRole role;

  /// How many blocks branch from this one.
  final int branches;

  /// What the block's mark wears.
  final Color color;
  final double width;
  final double height;
  final bool picked;
  final bool grounded;

  // The board is a canvas measured once (heightOfFace): its words zoom with
  // the board, never with the phone's font size, and inherit nothing from the
  // page around them (the theme's body text carries letter-spacing).
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: DefaultTextStyle(
      style: BlockLook.note(Ds.ink),
      child: switch (face.kind) {
        FaceKind.words => WordsTile(
          face: face,
          role: role,
          branches: branches,
          color: color,
          width: width,
          height: height,
          picked: picked,
          grounded: grounded,
        ),
        FaceKind.picture => _framed(
          Image.network(
            face.imageUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, _, _) => Icon(LucideIcons.imageOff, size: 22, color: Ds.faint),
          ),
        ),
        FaceKind.framed => _framed(_card()),
      },
    ),
  );

  Widget _framed(Widget child) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Ds.raise,
      borderRadius: BorderRadius.circular(DsGeom.radius),
      boxShadow: picked
          ? [
              BoxShadow(color: Ds.accent, spreadRadius: 2.5),
              BoxShadow(color: Ds.accentMix(45), blurRadius: 18, spreadRadius: 2),
            ]
          : null,
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  Widget _card() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        height: BlockLook.strip,
        color: Ds.veilHi,
        padding: const EdgeInsets.symmetric(horizontal: BlockLook.framePad),
        alignment: Alignment.centerLeft,
        child: Text(face.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: BlockLook.stripName),
      ),
      if (face.words.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(BlockLook.framePad, BlockLook.framePad, BlockLook.framePad, 0),
          child: Text(
            face.words,
            maxLines: BlockLook.frameLines,
            overflow: TextOverflow.ellipsis,
            style: BlockLook.frameWords,
          ),
        ),
    ],
  );
}
