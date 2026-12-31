import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/press.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../wisp/chapter_span.dart';

/// Which chapters of the detailed outline go into the PDF: all of them, one,
/// or a run. The page always reads the whole book; only the export asks.
/// Resolves with the run, or null when the sheet was closed.
Future<ChapterSpan?> showExportChaptersSheet(BuildContext context, {required List<String> chapters}) =>
    showGkSheet<ChapterSpan>(
      context,
      header: SheetHeader(eyebrow: 'Which chapters', onClose: () => Navigator.of(context).pop()),
      builder: (context) => _ExportChapters(chapters: chapters),
    );

class _ExportChapters extends StatefulWidget {
  const _ExportChapters({required this.chapters});
  final List<String> chapters;

  @override
  State<_ExportChapters> createState() => _ExportChaptersState();
}

class _ExportChaptersState extends State<_ExportChapters> {
  ChapterSpan? _span;

  @override
  Widget build(BuildContext context) {
    final span = _span;
    final last = widget.chapters.length - 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: UiText(
            'Tap a chapter to export it alone, then another to take every chapter between them.',
            step: DsText.ui,
            color: Ds.mid,
          ),
        ),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: widget.chapters.length,
            itemBuilder: (context, i) => _ChapterRow(
              name: widget.chapters[i],
              picked: span != null && i >= span.from && i <= span.to,
              onPressed: () => setState(() => _span = tapChapter(_span, i)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: GkButton(
            label: span == null ? 'Export every chapter' : 'Export these chapters',
            wide: true,
            lit: true,
            onPressed: () => Navigator.of(context).pop(span ?? (from: 0, to: last)),
          ),
        ),
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.name, required this.picked, required this.onPressed});
  final String name;
  final bool picked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: picked,
    child: Press(
      onPressed: onPressed,
      semanticLabel: name,
      builder: (context, pressed) => Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        color: pressed ? Ds.veilHi : (picked ? Ds.veil : const Color(0x00000000)),
        child: Row(
          children: [
            Expanded(child: UiText(name, color: picked ? Ds.hi : Ds.soft, maxLines: 1)),
            if (picked) Icon(LucideIcons.check, size: 15, color: Ds.accent),
          ],
        ),
      ),
    ),
  );
}
