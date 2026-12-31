import 'package:flutter/material.dart';

import '../../ui/surface.dart';
import '../corkboard/board_preview.dart';
import '../corkboard/board_screen.dart';
import 'veil_section.dart';

/// How a magic system works, as the mind map the server draws when the
/// interview ends or the card is filled from the book. A press opens it in
/// Ouija Board, where it is read close and changed. The page mounts it only
/// for a card that has one. The phone web's `EntityMindMap.tsx`.
class EntityMindMap extends StatelessWidget {
  const EntityMindMap({super.key, required this.projectId, required this.boardId});
  final String projectId;
  final String boardId;

  @override
  Widget build(BuildContext context) => VeilSection(
    title: 'Board',
    child: LitSurface(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BoardScreen(projectId: projectId, boardId: boardId),
        ),
      ),
      semanticLabel: 'Open this board in Ouija Board',
      clip: true,
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        // 300 tall with the padding
        height: 276,
        child: BoardPreview(projectId: projectId, boardId: boardId),
      ),
    ),
  );
}
