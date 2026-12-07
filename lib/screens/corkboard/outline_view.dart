import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_editor.dart';
import '../../corkboard/board_math.dart';
import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../mara/chapters/status_dot.dart';

/// The same board read top to bottom: each idea under the one it grows from.
/// Tapping one opens it; under the picked one, a line to grow another.
class OutlineView extends StatelessWidget {
  const OutlineView({super.key, required this.editor, required this.faces, required this.onOpen, required this.onGrow});
  final BoardEditor editor;
  final Map<String, BlockFace> faces;
  final void Function(String id) onOpen;
  final void Function(String id) onGrow;

  @override
  Widget build(BuildContext context) {
    final lines = outlineOf(editor.blocks);
    final top = MediaQuery.paddingOf(context).top + 80;
    final bottom = MediaQuery.paddingOf(context).bottom + 110;
    if (lines.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Nothing on the board yet. Add a note to start.',
            textAlign: TextAlign.center,
            style: DsStyle.prose(const DsStep(17, 24), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
          ),
        ),
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(16, top, 16, bottom),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
          child: Text(
            'The same board, read from the idea it grows from.',
            style: DsStyle.prose(const DsStep(16, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
          ),
        ),
        for (final line in lines) ...[
          _Line(
            face: faces[line.block.id]!,
            depth: line.depth,
            picked: line.block.id == editor.picked,
            onTap: () => onOpen(line.block.id),
          ),
          if (line.block.id == editor.picked)
            Padding(
              padding: EdgeInsets.only(left: 22.0 * (line.depth + 1)),
              child: Press(
                onPressed: () => onGrow(line.block.id),
                semanticLabel: 'Grow an idea from this',
                builder: (context, pressed) => Container(
                  height: DsGeom.row,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Icon(LucideIcons.plus, size: 16, color: Ds.accent),
                      const SizedBox(width: 12),
                      Text(
                        'Grow an idea from this',
                        style: DsStyle.ui(DsText.body, color: Ds.accent, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.face, required this.depth, required this.picked, required this.onTap});
  final BlockFace face;
  final int depth;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final root = depth == 0;
    final text = face.title.isNotEmpty ? face.title : (face.words.trim().isEmpty ? 'An empty idea' : face.words.trim());
    return Padding(
      padding: EdgeInsets.only(left: 22.0 * depth),
      child: Press(
        onPressed: onTap,
        semanticLabel: text,
        builder: (context, pressed) => Container(
          constraints: const BoxConstraints(minHeight: DsGeom.row),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: picked ? Ds.veilHi : (pressed ? Ds.veil : null),
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Row(
            children: [
              if (face.isPicture)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 44, height: 32, child: Image.network(face.imageUrl!, fit: BoxFit.cover)),
                )
              else
                StatusDot(picked || root ? Ds.accent : Ds.edgeHi, size: root ? 10 : 6, glow: picked || root),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: root
                      ? DsStyle.prose(const DsStep(21, 26))
                      : DsStyle.ui(
                          DsText.body,
                          color: picked ? Ds.hi : Ds.ink,
                          weight: picked ? FontWeight.w600 : FontWeight.w400,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
