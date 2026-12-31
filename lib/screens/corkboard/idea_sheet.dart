import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_editor.dart';
import '../../ds/tokens.dart';
import '../../server/dto/corkboard.dart';
import '../../server/dto/media.dart';
import '../../ui/button.dart';
import '../../ui/press.dart';
import '../../ui/sheet.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';

/// What the author chose to do with a block from its sheet. Writing a note's
/// words happens in the sheet itself.
enum IdeaAction { grow, wire, ask, remove }

/// A tapped block, opened: a note's words to write, what it is wired to, and
/// what to do with it.
Future<IdeaAction?> showIdeaSheet(
  BuildContext context, {
  required BoardEditor editor,
  required Map<String, MediaItem> items,
  required String blockId,
  ResearchRun? run,
}) {
  final block = editor.blocks.firstWhere((b) => b.id == blockId);
  final eyebrow = block.isNote ? 'Idea on ${editor.name}' : 'From your library';
  return showGkSheet<IdeaAction>(
    context,
    header: SheetHeader(eyebrow: eyebrow, onClose: () => Navigator.of(context).pop()),
    builder: (sheet) => _IdeaSheet(editor: editor, items: items, blockId: blockId, run: run),
  );
}

class _IdeaSheet extends StatefulWidget {
  const _IdeaSheet({required this.editor, required this.items, required this.blockId, this.run});
  final BoardEditor editor;
  final Map<String, MediaItem> items;
  final String blockId;
  final ResearchRun? run;

  @override
  State<_IdeaSheet> createState() => _IdeaSheetState();
}

class _IdeaSheetState extends State<_IdeaSheet> {
  late final _words = TextEditingController(
    text: widget.editor.blocks.firstWhere((b) => b.id == widget.blockId).note ?? '',
  );

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _close(IdeaAction action) => Navigator.of(context).pop(action);

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final block = editor.blocks.firstWhere((b) => b.id == widget.blockId);
    final face = faceOf(block, widget.items, run: widget.run);
    final parent = editor.blocks.where((b) => b.id == block.plugged?.into).firstOrNull;
    final kids = editor.blocks.where((b) => b.plugged?.into == block.id).toList();
    String label(String id) {
      final f = faceOf(editor.blocks.firstWhere((b) => b.id == id), widget.items, run: widget.run);
      final text = f.title.isNotEmpty ? f.title : f.words;
      return text.trim().isEmpty ? 'An empty idea' : text.trim().split('\n').first;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (block.isNote)
            TextField(
              controller: _words,
              autofocus: block.note!.isEmpty,
              minLines: 1,
              maxLines: 6,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (words) => editor.write(block.id, words),
              cursorColor: Ds.accent,
              style: DsStyle.prose(DsText.title),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                counterText: '',
                hintText: 'Write an idea',
                hintStyle: DsStyle.prose(DsText.title, color: Ds.faint),
              ),
            )
          else ...[
            if (face.title.isNotEmpty) Text(face.title, style: DsStyle.prose(DsText.title)),
            if (face.words.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                face.words,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: Ds.mid),
              ),
            ],
          ],
          if (parent != null || kids.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Eyebrow('Wired to'),
            const SizedBox(height: 8),
            if (parent != null) _WiredRow(icon: LucideIcons.chevronUp, text: label(parent.id)),
            for (final k in kids) _WiredRow(icon: LucideIcons.chevronDown, text: label(k.id)),
          ],
          const SizedBox(height: 20),
          GkButton(
            label: 'Grow an idea from this',
            wide: true,
            leading: Icon(LucideIcons.plus, size: 16, color: Ds.hi),
            onPressed: () => _close(IdeaAction.grow),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GkButton(
                  label: 'Wire to another',
                  variant: ButtonVariant.outline,
                  wide: true,
                  onPressed: () => _close(IdeaAction.wire),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GkButton(
                  label: 'Ask about this',
                  variant: ButtonVariant.outline,
                  wide: true,
                  onPressed: () => _close(IdeaAction.ask),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Press(
            onPressed: () => _close(IdeaAction.remove),
            semanticLabel: 'Take off the board',
            builder: (context, pressed) => SizedBox(
              height: DsGeom.row,
              child: Center(
                child: Text(
                  'Take off the board',
                  style: DsStyle.ui(DsText.body, color: pressed ? Ds.hi : Ds.destructive, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WiredRow extends StatelessWidget {
  const _WiredRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Surface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: ConstrainedBox(
        // 44 tall with the padding
        constraints: const BoxConstraints(minHeight: 24),
        child: Row(
          children: [
            Icon(icon, size: 16, color: Ds.low),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: Ds.ink),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
