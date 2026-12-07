import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/wisp.dart';
import '../../../ui/dot.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import '../../../wisp/critique.dart';
import 'critique_note_view.dart';

/// Hue is state: fits is done, a choice to weigh is attention, a flag danger.
Color checkColor(CheckStatus status) => switch (status) {
  CheckStatus.fits => Ds.done,
  CheckStatus.consider => Ds.attention,
  CheckStatus.flag => Ds.destructive,
};

/// One focus of a critique: its state over its title, the reading, the
/// checks, a note from the margin, what works and what to try. A focus where
/// everything fits starts folded to its first paragraph and opens on a tap.
class CritiqueSectionView extends StatefulWidget {
  const CritiqueSectionView({super.key, required this.section, required this.note});
  final CritiqueSection section;
  final CritiqueNote? note;

  @override
  State<CritiqueSectionView> createState() => _CritiqueSectionViewState();
}

class _CritiqueSectionViewState extends State<CritiqueSectionView> {
  late bool _open = widget.section.state != CheckStatus.fits;

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final state = section.state;
    final paragraphs = section.reading.split(RegExp(r'\n\s*\n')).where((p) => p.trim().isNotEmpty).toList();
    final line = focusLine(section.focus);

    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Dot(color: checkColor(state)),
            const SizedBox(width: 8),
            Eyebrow(sectionEyebrow(state), color: Ds.mid),
          ],
        ),
        const SizedBox(height: 8),
        BrandTitle(focusTitle(section.focus), size: BrandTitleSize.chrome),
        if (line != null) ...[
          const SizedBox(height: 2),
          Text(line, style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic)),
        ],
      ],
    );

    if (!_open) {
      return Press(
        onPressed: () => setState(() => _open = true),
        semanticLabel: '${focusTitle(section.focus)}, ${sectionEyebrow(state)}. Open',
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: pressed ? Ds.veilHi : Ds.veil,
            borderRadius: BorderRadius.circular(DsGeom.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              head,
              if (paragraphs.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  paragraphs.first,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.prose(DsText.body, color: Ds.soft),
                ),
              ],
              const SizedBox(height: 10),
              UiText('Read it all', step: DsText.ui, color: Ds.accent300, weight: FontWeight.w600),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        head,
        for (final p in paragraphs) ...[
          const SizedBox(height: 12),
          Text(p, style: DsStyle.prose(DsText.body, color: Ds.ink)),
        ],
        if (section.checks.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (final check in section.checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Dot(color: checkColor(check.status), size: 6, semanticLabel: checkLabel(check.status)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiText(check.label, step: DsText.ui, color: Ds.hi, weight: FontWeight.w600),
                        const SizedBox(height: 2),
                        UiText(check.finding, step: DsText.ui, color: Ds.soft),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (widget.note case final note?) ...[
          const SizedBox(height: 8),
          CritiqueNoteView(note: note),
        ],
        if (section.works.isNotEmpty) _list('What works', section.works),
        if (section.suggestions.isNotEmpty) _list('To try', section.suggestions),
      ],
    );
  }

  Widget _list(String title, List<String> items) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(title),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.only(top: 8), child: Dot(color: Ds.mid, size: 4)),
                const SizedBox(width: 10),
                Expanded(child: UiText(item, color: Ds.soft)),
              ],
            ),
          ),
      ],
    ),
  );
}
