import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_math.dart';
import '../../corkboard/providers.dart';
import '../../media/library.dart';
import '../../server/dto/corkboard.dart';
import '../../server/dto/media.dart';
import 'board_scene.dart';

/// A board in miniature, fitted into the room it is given: a picture, not a
/// place — nothing in it answers a finger. Empty until the board is read. The
/// phone web's `BoardPreview.tsx`.
class BoardPreview extends ConsumerWidget {
  const BoardPreview({super.key, required this.projectId, required this.boardId});
  final String projectId;
  final String boardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks =
        ref.watch(boardProvider((projectId: projectId, boardId: boardId))).value?.blocks ?? const <BoardBlock>[];
    final library = ref.watch(libraryProvider(projectId)).value;
    final run = ref.watch(researchRunsProvider(projectId)).value?.where((r) => r.boardId == boardId).firstOrNull;
    if (blocks.isEmpty) return const SizedBox.shrink();
    final items = {for (final i in library?.items ?? const <MediaItem>[]) i.id: i};
    final heights = heightsOf(blocks, items, run: run);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: FittedBox(
          child: BoardScene(
            blocks: blocks,
            faces: {for (final b in blocks) b.id: faceOf(b, items, run: run)},
            heights: heights,
            grounded: false,
            frame: _previewFrame(blocks, heights),
          ),
        ),
      ),
    );
  }
}

/// The blocks and a little air: no room for the grow knob here, and never so
/// narrow that one note fills the card at twice its size.
Rect _previewFrame(List<BoardBlock> blocks, Heights heights) {
  final b = boundsOf(blocks, heights);
  final tight = Rect.fromLTRB(b.x - 24, b.y - 24, b.right + 24, b.bottom + 24);
  const minWidth = 420.0;
  if (tight.width >= minWidth) return tight;
  return Rect.fromCenter(center: tight.center, width: minWidth, height: tight.height);
}
