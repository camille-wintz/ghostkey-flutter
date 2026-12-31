import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../ds/tokens.dart';
import '../../../../ui/button.dart';
import '../../../../ui/dot.dart';
import '../../../../ui/press.dart';
import '../../../../ui/text.dart';
import '../../../../wisp/critique.dart';
import '../../../../wisp/page_turner.dart';
import 'step_arrow.dart';

/// Under the page: the note picked, what it reads for, and the arrows to the
/// ones before and after it. After the last, what the pages could not show.
class MarginNotePanel extends StatelessWidget {
  const MarginNotePanel({
    super.key,
    required this.turner,
    required this.hidden,
    required this.onNote,
    required this.onReadAll,
  });
  final PageTurner turner;

  /// Notes a preview held back.
  final int hidden;
  final ValueChanged<int> onNote;
  final VoidCallback onReadAll;

  @override
  Widget build(BuildContext context) {
    final note = turner.note;
    final active = turner.active;
    final total = turner.book.notes.length;
    final prev = turner.prevNote;
    final next = turner.nextNote;
    final focus = note?.focus;
    final unplaced = turner.book.unplaced;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Ds.raise,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(DsGeom.radius)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
              child: Row(
                children: [
                  StepArrow(
                    forward: false,
                    label: 'Previous note',
                    onPressed: prev == null ? null : () => onNote(prev),
                  ),
                  Expanded(
                    child: UiText(
                      active != null
                          ? 'Note ${active + 1} of $total'
                          : total == 1
                          ? '1 note'
                          : '$total notes',
                      step: DsText.ui,
                      color: Ds.mid,
                      align: TextAlign.center,
                    ),
                  ),
                  StepArrow(forward: true, label: 'Next note', onPressed: next == null ? null : () => onNote(next)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Each note opens at its first line.
                key: ValueKey((turner.page, active)),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (note == null)
                      Text(
                        'Your editor read this page without a word.',
                        textAlign: TextAlign.center,
                        style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                      )
                    else
                      // Back to its passage, once the page was scrolled away.
                      Press(
                        onPressed: () => onNote(active!),
                        builder: (context, pressed) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (focus != null) ...[
                              Row(
                                children: [
                                  const Dot(),
                                  const SizedBox(width: 8),
                                  Flexible(child: Eyebrow(focusShort(focus), color: Ds.accent300)),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(note.note, style: DsStyle.prose(const DsStep(17, 26), color: Ds.ink)),
                            if (note.at == null) ...[
                              const SizedBox(height: 10),
                              UiText(
                                note.quote == null ? 'On the chapter as a whole' : 'On a passage since rewritten:',
                                step: DsText.ui,
                                color: Ds.mid,
                              ),
                              if (note.quote case final quote?)
                                Text(
                                  '“$quote”',
                                  style: DsStyle.prose(
                                    DsText.body,
                                    color: Ds.soft,
                                  ).copyWith(fontStyle: FontStyle.italic),
                                ),
                            ],
                          ],
                        ),
                      ),
                    if (next == null && hidden > 0) ...[
                      const SizedBox(height: 16),
                      UiText(
                        'Your editor left $hidden more ${hidden == 1 ? 'note' : 'notes'} in the margins.',
                        step: DsText.ui,
                        color: Ds.soft,
                      ),
                      const SizedBox(height: 10),
                      GkButton(
                        label: 'Read them all',
                        wide: true,
                        onPressed: onReadAll,
                        leading: Icon(LucideIcons.lock, size: 14, color: Ds.accent),
                      ),
                    ],
                    if (next == null && unplaced > 0) ...[
                      const SizedBox(height: 12),
                      UiText(
                        unplaced == 1
                            ? '1 note was on a chapter no longer in the book.'
                            : '$unplaced notes were on chapters no longer in the book.',
                        step: DsText.ui,
                        color: Ds.mid,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
