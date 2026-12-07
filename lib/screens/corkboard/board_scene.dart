import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_math.dart';
import '../../ds/tokens.dart';
import '../../server/dto/corkboard.dart';
import 'block_tile.dart';
import 'wire_painter.dart';

/// Room around the blocks, in world units, so a block at the edge can still
/// be dragged out and the plus beside it still reached.
const sceneMargin = 160.0;

/// A board drawn at world scale: the wires, then the blocks in stacking
/// order, the picked one with the plus that grows an idea from it. Sized to
/// the blocks' bounds plus a margin; the viewer around it pans and zooms.
/// With no callbacks it is a picture — the board list's preview.
class BoardScene extends StatelessWidget {
  const BoardScene({
    super.key,
    required this.blocks,
    required this.faces,
    required this.heights,
    this.picked,
    this.onTap,
    this.onGrow,
    this.onDrag,
    this.onDragEnd,
    this.frame,
  });

  final List<BoardBlock> blocks;
  final Map<String, BlockFace> faces;
  final Map<String, double> heights;
  final String? picked;
  final void Function(String id)? onTap;
  final void Function(String id)? onGrow;

  /// A held block moved by this much, in world units.
  final void Function(String id, Offset by)? onDrag;
  final VoidCallback? onDragEnd;

  /// The part of the world drawn, when the caller holds it still (an
  /// editable board, so a move never shifts the page under the finger).
  /// Default: the blocks' bounds and a margin.
  final Rect? frame;

  Rect get _frame {
    if (frame != null) return frame!;
    final b = boundsOf(blocks, heights);
    return Rect.fromLTRB(b.x - sceneMargin, b.y - sceneMargin, b.right + sceneMargin, b.bottom + sceneMargin);
  }

  /// The world point at the scene's top-left.
  Offset get origin => _frame.topLeft;
  Size get size => _frame.size;

  @override
  Widget build(BuildContext context) {
    final o = origin;
    final ordered = [...blocks]..sort((a, b) => a.z.compareTo(b.z));
    final pickedBlock = blocks.where((b) => b.id == picked).firstOrNull;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: WirePainter(blocks: blocks, heights: heights, origin: o, picked: picked),
            ),
          ),
          for (final b in ordered)
            Positioned(
              left: b.x - o.dx,
              top: b.y - o.dy,
              child: _Held(
                id: b.id,
                onTap: onTap,
                onDrag: onDrag,
                onDragEnd: onDragEnd,
                child: BlockTile(
                  face: faces[b.id] ?? const BlockFace(title: '', body: ''),
                  width: b.width,
                  height: heights[b.id] ?? 80,
                  picked: b.id == picked,
                  tint: b.tint,
                ),
              ),
            ),
          if (pickedBlock != null && onGrow != null)
            Positioned(
              left: pickedBlock.x + pickedBlock.width - o.dx - 8,
              top: pickedBlock.y + (heights[pickedBlock.id] ?? 80) / 2 - o.dy - 22,
              child: _GrowKnob(onPressed: () => onGrow!(pickedBlock.id)),
            ),
        ],
      ),
    );
  }
}

/// A block that answers a tap, and a hold-then-drag that carries its branch.
class _Held extends StatelessWidget {
  const _Held({required this.id, required this.child, this.onTap, this.onDrag, this.onDragEnd});
  final String id;
  final Widget child;
  final void Function(String id)? onTap;
  final void Function(String id, Offset by)? onDrag;
  final VoidCallback? onDragEnd;

  @override
  Widget build(BuildContext context) {
    if (onTap == null && onDrag == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap == null ? null : () => onTap!(id),
      onLongPressStart: onDrag == null ? null : (_) => onTap?.call(id),
      onLongPressMoveUpdate: onDrag == null ? null : (d) => onDrag!(id, d.localOffsetFromOrigin),
      onLongPressEnd: onDragEnd == null ? null : (_) => onDragEnd!(),
      child: child,
    );
  }
}

/// The glowing plus on the picked block's edge: grow an idea from it.
class _GrowKnob extends StatelessWidget {
  const _GrowKnob({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Grow an idea from this',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Ds.accent,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Ds.accentMix(60), blurRadius: 14)],
            ),
            child: Icon(LucideIcons.plus, size: 18, color: Ds.void_),
          ),
        ),
      ),
    ),
  );
}
