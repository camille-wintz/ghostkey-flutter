import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../timelines/point_draft.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/page_notice.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'lane_chip.dart';
import 'point_when.dart';
import 'weight_switch.dart';

/// What the event sheet holds, in the desk card's order.
class PointForm extends StatelessWidget {
  const PointForm({
    super.key,
    required this.draft,
    required this.timelines,
    required this.chapterNumber,
    required this.leaving,
    required this.onDone,
    required this.onRemove,
    required this.onDiscard,
  });

  final PointDraft draft;
  final List<Timeline> timelines;
  final Map<String, int> chapterNumber;
  final bool leaving;
  final VoidCallback onDone;
  final VoidCallback onRemove;

  /// Close and lose what would not save.
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: draft,
    builder: (context, _) {
      final point = draft.stored;
      final chapter = point.chapter;
      final number = chapterNumber[point.documentId];
      final others = [
        for (final (i, t) in timelines.indexed)
          if (t.id != point.timelineId) (id: t.id, name: t.name, index: i),
      ];

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 4, DsGeom.panelPad, DsGeom.panelPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (point.bare)
              Text(chapter?.title ?? 'Chapter', style: DsStyle.prose(DsText.title, color: Ds.hi))
            else
              _Leaving(onLeft: draft.save, child: _NameField(controller: draft.title)),
            const SizedBox(height: 14),
            PointWhen(draft: draft, timelines: timelines),
            if (point.workedOut case final why? when why.isNotEmpty) ...[
              const SizedBox(height: 14),
              Surface(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Icon(LucideIcons.sparkles, size: 15, color: Ds.accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _Soft('Worked out: $why')),
                  ],
                ),
              ),
            ],
            if (chapter != null) ...[
              const SizedBox(height: 14),
              _Told([if (number != null) 'Chapter $number', chapter.title].join(' · ')),
            ],
            if (!point.bare) ...[
              const SizedBox(height: 20),
              const Eyebrow('Weight'),
              const SizedBox(height: 8),
              WeightSwitch(value: draft.weight, onChanged: draft.setWeight),
            ],
            const SizedBox(height: 20),
            const Eyebrow('Notes'),
            const SizedBox(height: 8),
            _Leaving(
              onLeft: draft.save,
              child: GkField(
                controller: draft.notes,
                placeholder: 'What happened, and why it matters to the story.',
                minLines: 3,
                maxLines: 8,
                maxLength: 4000,
              ),
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Eyebrow('Also on'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final lane in others)
                    LaneChip(
                      name: lane.name,
                      index: lane.index,
                      on: draft.alsoOn.contains(lane.id),
                      onPressed: () => draft.toggleLane(lane.id),
                    ),
                ],
              ),
            ],
            if (point.quote case final quote? when quote.isNotEmpty) ...[
              const SizedBox(height: 18),
              _Soft('“$quote”'),
            ],
            if (point.found && !point.authorTouched) ...[
              const SizedBox(height: 14),
              UiText(
                "Placed by Find timelines. Change anything and it's yours — a re-run leaves it alone.",
                step: DsText.ui,
                color: Ds.low,
              ),
            ],
            const SizedBox(height: 22),
            if (draft.error case final error?) PageNotice(error, error: true),
            GkButton(label: 'Done', wide: true, lit: true, busy: leaving, onPressed: onDone),
            if (draft.error != null && draft.dirty) ...[
              const SizedBox(height: 10),
              GkButton(
                label: 'Close without saving',
                variant: ButtonVariant.outline,
                wide: true,
                disabled: leaving,
                onPressed: onDiscard,
              ),
            ],
            const SizedBox(height: 10),
            GkButton(
              label: 'Delete',
              variant: ButtonVariant.outline,
              wide: true,
              disabled: leaving,
              onPressed: onRemove,
            ),
          ],
        ),
      );
    },
  );
}

/// Runs `onLeft` when the field inside loses the cursor.
class _Leaving extends StatelessWidget {
  const _Leaving({required this.onLeft, required this.child});
  final VoidCallback onLeft;
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (focused) {
      if (!focused) onLeft();
    },
    child: child,
  );
}

/// The event's name, typed over in the voice it is read in.
class _NameField extends StatelessWidget {
  const _NameField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 1,
    maxLines: 4,
    maxLength: 200,
    keyboardType: TextInputType.text,
    textInputAction: TextInputAction.done,
    textCapitalization: TextCapitalization.sentences,
    cursorColor: Ds.accent,
    style: DsStyle.prose(DsText.title, color: Ds.hi),
    decoration: InputDecoration(
      isDense: true,
      counterText: '',
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      hintText: 'Name this moment',
      hintStyle: DsStyle.prose(DsText.title, color: Ds.faint),
      suffixIcon: ExcludeSemantics(child: Icon(LucideIcons.pencil, size: 15, color: Ds.faint)),
      suffixIconConstraints: const BoxConstraints(minWidth: 28),
    ),
  );
}

/// The chapter that tells it, on its own surface step.
class _Told extends StatelessWidget {
  const _Told(this.chapter);
  final String chapter;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        SizedBox(width: 68, child: UiText('Told in', step: DsText.ui, color: Ds.low)),
        Expanded(child: UiText(chapter, color: Ds.hi, weight: FontWeight.w500)),
      ],
    ),
  );
}

class _Soft extends StatelessWidget {
  const _Soft(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontSize: 16, fontStyle: FontStyle.italic),
  );
}
