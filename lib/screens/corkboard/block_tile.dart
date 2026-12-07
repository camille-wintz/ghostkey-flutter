import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/block_face.dart';
import '../../ds/tokens.dart';

/// One block as the board draws it: a note's words, a library text with its
/// name, or a picture. The picked block wears the accent ring and gives off
/// its light; an empty note says what it is for.
class BlockTile extends StatelessWidget {
  const BlockTile({
    super.key,
    required this.face,
    required this.width,
    required this.height,
    this.picked = false,
    this.tint,
  });
  final BlockFace face;
  final double width;
  final double height;
  final bool picked;

  /// The block's colour, as a ramp slot (1…6).
  final int? tint;

  @override
  Widget build(BuildContext context) {
    final ring = picked
        ? [
            BoxShadow(color: Ds.accent, spreadRadius: 2.5),
            BoxShadow(color: Ds.accentMix(45), blurRadius: 18, spreadRadius: 2),
          ]
        : null;
    final radius = BorderRadius.circular(14);

    if (face.isPicture) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: Ds.surf, borderRadius: radius, boxShadow: ring),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          face.imageUrl!,
          fit: BoxFit.cover,
          errorBuilder: (context, _, _) => Icon(LucideIcons.imageOff, size: 22, color: Ds.faint),
        ),
      );
    }

    final empty = face.title.isEmpty && face.words.isEmpty;
    // The board is a canvas measured once (heightOfFace): its words zoom with
    // the board, never with the phone's font size, and inherit nothing from
    // the page around them (the theme's body text carries letter-spacing).
    return MediaQuery.withNoTextScaling(
      child: DefaultTextStyle(
        style: BlockLook.words,
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: BlockLook.padX, vertical: BlockLook.padY),
          decoration: BoxDecoration(
            color: tint == null
                ? (picked ? Ds.raise : Ds.surf)
                : Color.lerp(picked ? Ds.raise : Ds.surf, Ds.track(tint! - 1), 0.22),
            borderRadius: radius,
            boxShadow: ring,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (face.title.isNotEmpty) ...[
                Text(face.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: BlockLook.title),
                if (face.words.isNotEmpty) const SizedBox(height: 4),
              ],
              if (face.words.isNotEmpty || empty)
                Text(
                  empty ? 'Write an idea' : face.words,
                  maxLines: BlockLook.maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: empty ? BlockLook.words.copyWith(color: Ds.faint) : BlockLook.words,
                ),
              if (face.sourceName != null) ...[
                const SizedBox(height: 6),
                Text(face.sourceName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: BlockLook.source),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
