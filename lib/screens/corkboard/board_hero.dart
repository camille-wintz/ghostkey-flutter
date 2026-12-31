import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_math.dart';
import '../../corkboard/providers.dart';
import '../../ds/tokens.dart';
import '../../media/library.dart';
import '../../server/dto/corkboard.dart';
import '../../server/dto/media.dart';
import '../../ui/button.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'board_scene.dart';

/// The board last worked on, as the room's one big thing: the board itself
/// in miniature, its name large, a soft line of what it holds, and the way in.
class BoardHero extends ConsumerWidget {
  const BoardHero({super.key, required this.projectId, required this.board, required this.onOpen});
  final String projectId;
  final BoardSummary board;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final full = ref.watch(boardProvider((projectId: projectId, boardId: board.id))).value;
    final library = ref.watch(libraryProvider(projectId)).value;
    final items = {for (final i in library?.items ?? const <MediaItem>[]) i.id: i};
    final blocks = full?.blocks ?? const <BoardBlock>[];
    final pictures = blocks.where((b) => !b.isNote && items[b.itemId]?.isImage == true).length;
    final ideas = blocks.length - pictures;

    final run = ref.watch(researchRunsProvider(projectId)).value?.where((r) => r.boardId == board.id).firstOrNull;
    final heights = heightsOf(blocks, items, run: run);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow('Where you left off', color: Ds.accent),
        const SizedBox(height: 14),
        LitSurface(
          onPressed: onOpen,
          semanticLabel: 'Open ${board.name}',
          clip: true,
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            // 210 tall with the padding
            height: 186,
            child: blocks.isEmpty
                ? const SizedBox.shrink()
                : IgnorePointer(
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
          ),
        ),
        const SizedBox(height: 16),
        BrandTitle(board.name, size: BrandTitleSize.hero),
        const SizedBox(height: 6),
        if (full != null)
          Text(
            _holds(ideas, pictures),
            style: DsStyle.prose(const DsStep(17, 24), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
          ),
        const SizedBox(height: 16),
        GkButton(label: 'Open the board', wide: true, onPressed: onOpen),
      ],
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

String _holds(int ideas, int pictures) {
  if (ideas == 0 && pictures == 0) return 'Empty, for now.';
  String n(int count, String one, String many) => count == 1 ? 'One $one' : '$count $many';
  if (pictures == 0) return '${n(ideas, 'idea', 'ideas')} on the board.';
  if (ideas == 0) return '${n(pictures, 'picture', 'pictures')} on the board.';
  return '${n(ideas, 'idea', 'ideas')} and ${n(pictures, 'picture', 'pictures').toLowerCase()}.';
}
