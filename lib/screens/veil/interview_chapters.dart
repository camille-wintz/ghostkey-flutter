import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import '../../veil/entity_writes.dart';
import 'interview_controls.dart';

/// The chapters beat: every chapter of the open book as a switch. One the
/// book already shows them in is lit and fixed; the rest plan them in or out,
/// saved as each is pressed. The desk's `BibleInterviewChapters`.
class InterviewChapters extends ConsumerStatefulWidget {
  const InterviewChapters({
    super.key,
    required this.interview,
    required this.moves,
    required this.projectId,
    required this.entity,
    required this.chapters,
  });

  final EntityInterview interview;
  final InterviewMoves moves;
  final String projectId;
  final BibleEntity entity;

  /// The book's chapters, folders flattened, in reading order.
  final List<DocumentSummary> chapters;

  @override
  ConsumerState<InterviewChapters> createState() => _InterviewChaptersState();
}

class _InterviewChaptersState extends ConsumerState<InterviewChapters> {
  bool _saving = false;
  bool _failed = false;

  /// The plan rebuilt from the chapter tree: manuscript order, and ids whose
  /// chapter is gone drop out rather than lingering. It replaces this card's
  /// plan in this book and nothing else.
  Future<void> _toggle(String id) async {
    final planned = widget.entity.plannedChapters.toSet();
    final next = [
      for (final c in widget.chapters)
        if (c.id == id ? !planned.contains(id) : planned.contains(c.id)) c.id,
    ];
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await editEntity(ref, widget.projectId, widget.entity.id, plannedChapters: next);
    } catch (e) {
      debugPrint('[veil:interview] plan save failed: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appears = widget.entity.chapters.toSet();
    final planned = widget.entity.plannedChapters.toSet();
    final picked = widget.chapters.where((c) => appears.contains(c.filename) || planned.contains(c.id)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.chapters.isEmpty)
          UiText('This book has no chapters yet. You can come back to this one.', color: Ds.mid)
        else
          for (final chapter in widget.chapters) ...[
            _ChapterSwitch(
              title: chapter.label,
              on: appears.contains(chapter.filename) || planned.contains(chapter.id),
              fixed: appears.contains(chapter.filename),
              disabled: _saving,
              onToggle: () => _toggle(chapter.id),
            ),
            const SizedBox(height: 8),
          ],
        if (_failed) ...[
          const SizedBox(height: 4),
          UiText("That didn't save. Try again.", step: DsText.ui, color: Ds.destructive),
        ],
        const SizedBox(height: 18),
        InterviewControls(
          interview: widget.interview,
          moves: widget.moves,
          skippable: false,
          primary: 'Next question',
          onPrimary: () => widget.moves.advance(done: picked > 0),
        ),
      ],
    );
  }
}

class _ChapterSwitch extends StatelessWidget {
  const _ChapterSwitch({
    required this.title,
    required this.on,
    required this.fixed,
    required this.disabled,
    required this.onToggle,
  });

  final String title;
  final bool on;

  /// The book already shows them here: lit, and not the author's to unpick.
  final bool fixed;
  final bool disabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: on,
    hint: fixed ? 'Already in this chapter' : null,
    child: Press(
      onPressed: fixed || disabled ? null : onToggle,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: on ? Ds.accentMix(14) : (pressed ? Ds.veilHi : Ds.surf),
          borderRadius: BorderRadius.circular(DsGeom.radius),
          boxShadow: on ? [BoxShadow(color: Ds.accentMix(24), blurRadius: 14, spreadRadius: -2)] : null,
        ),
        child: Row(
          children: [
            SizedBox(width: 18, child: on ? Icon(LucideIcons.check, size: 15, color: Ds.accent300) : null),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.ui, color: on ? Ds.hi : Ds.mid),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
