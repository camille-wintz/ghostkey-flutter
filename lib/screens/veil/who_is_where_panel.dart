import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../ui/button.dart';
import '../../ui/press.dart';
import '../../ui/progress_line.dart';
import '../../veil/map_marks.dart';
import '../../veil/maps.dart';
import '../../veil/roster.dart';
import '../../veil/who_is_where.dart';
import '../../veil/whereabouts.dart';
import 'chapter_strip.dart';
import 'whereabouts_row.dart';

/// Who is where on a map, a chapter — or a run of chapters — at a time: the
/// chapter in view, the strip of the book's chapters, then everyone the
/// chapter leaves on the map, grouped by place, and who it leaves elsewhere.
class WhoIsWherePanel extends ConsumerWidget {
  const WhoIsWherePanel({super.key, required this.mapKey, required this.map});
  final MapKey mapKey;
  final MapDetail map;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(placeIndexProvider(mapKey.projectId));
    final run = ref.watch(placeIndexRunProvider(mapKey.projectId));
    final value = index.value;
    if (value == null) {
      if (index.isLoading) {
        return const Padding(
          padding: EdgeInsets.only(top: 24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return _FirstRead(
        running: run.running,
        step: run.progress?.label,
        error: run.error ?? (index.hasError ? messageFor(index.error!) : null),
        onRead: () => ref.read(placeIndexRunProvider(mapKey.projectId).notifier).read(),
      );
    }
    if (value.chapters.isEmpty) {
      return const _Quiet('Your book has no chapters to read yet.');
    }
    final selection = ref.watch(whoIsWhereProvider(mapKey));
    final who = ref.read(whoIsWhereProvider(mapKey).notifier);
    final count = value.chapters.length;
    final span = spanOf(selection, count);
    final moving = selection.range ? (selection.until ?? span.last).clamp(0, count - 1) : span.first;
    final positions = positionsFor(map.drawing, value, selection);
    final cast = castOf(value);
    void pick(int i) => selection.range ? who.showUntil(i) : who.show(i);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (run.running) ProgressLine(run.progress?.label ?? 'Reading the chapters edited since…'),
        _ChapterHead(
          index: value,
          first: span.first,
          last: span.last,
          onPrevious: moving > 0 ? () => pick(moving - 1) : null,
          onNext: moving < count - 1 ? () => pick(moving + 1) : null,
        ),
        const SizedBox(height: 14),
        ChapterStrip(count: count, first: span.first, last: span.last, current: moving, onPick: pick),
        const SizedBox(height: 4),
        Row(
          children: [
            Text('1', style: DsStyle.ui(DsText.eyebrow, color: Ds.low)),
            const Spacer(),
            _SpanSwitch(range: selection.range, onRange: (r) => who.setRange(r, count)),
            const Spacer(),
            Text('$count', style: DsStyle.ui(DsText.eyebrow, color: Ds.low)),
          ],
        ),
        const SizedBox(height: 16),
        if (positions == null)
          const _Quiet("This chapter hasn't been read yet.")
        else ...[
          if (positions.placed.isEmpty) const _Quiet('Nobody this chapter places is on this map.'),
          for (final (i, g) in positions.placed.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: WhereaboutsRow(
                lead: i == 0,
                names: g.names,
                colors: [for (final n in g.names) personColor(cast, n)],
                place: g.place.name,
              ),
            ),
          if (positions.offMap.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Text(
                'Not on this map: ${positions.offMap.map((o) => '${titleCase(o.name)}, in ${o.place}').join('; ')}.',
                style: DsStyle.prose(const DsStep(15, 21), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ],
    );
  }
}

/// "Chapter 12" over its name, the arrows either side, and the chapter's
/// number large and ghosted behind.
class _ChapterHead extends StatelessWidget {
  const _ChapterHead({
    required this.index,
    required this.first,
    required this.last,
    required this.onPrevious,
    required this.onNext,
  });
  final PlaceIndex index;
  final int first;
  final int last;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final ranged = last > first;
    final title = ranged ? 'Chapters ${first + 1}–${last + 1}' : 'Chapter ${first + 1}';
    final name = _name(index.chapters[ranged ? last : first].chapter, ranged ? last : first);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -10,
          top: -34,
          child: ExcludeSemantics(
            child: Text(
              '${(ranged ? last : first) + 1}',
              style: DsStyle.prose(const DsStep(140, 140), color: Ds.hi.withValues(alpha: 0.06)),
            ),
          ),
        ),
        Row(
          children: [
            _Arrow(icon: LucideIcons.chevronLeft, label: 'Previous chapter', onPressed: onPrevious),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, textAlign: TextAlign.center, style: DsStyle.prose(DsText.title)),
                  ),
                  if (name != null)
                    Text(
                      ranged ? 'to $name' : name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsStyle.prose(const DsStep(16, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _Arrow(icon: LucideIcons.chevronRight, label: 'Next chapter', onPressed: onNext),
          ],
        ),
      ],
    );
  }

  /// The chapter's own name, when its file has one beyond its number.
  String? _name(String filename, int i) {
    final name = filename.replaceFirst(RegExp(r'\.md$', caseSensitive: false), '').trim();
    final bare = RegExp(r'^(chapter|chapitre|ch\.?)?\s*\d+$', caseSensitive: false);
    return name.isEmpty || bare.hasMatch(name) ? null : name;
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: pressed ? Ds.raise : Ds.surf,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Icon(icon, size: 18, color: onPressed == null ? Ds.faint : Ds.soft),
    ),
  );
}

class _SpanSwitch extends StatelessWidget {
  const _SpanSwitch({required this.range, required this.onRange});
  final bool range;
  final ValueChanged<bool> onRange;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _word('One chapter', !range, () => onRange(false)),
      Text('  ·  ', style: DsStyle.ui(DsText.eyebrow, color: Ds.low)),
      _word('A range', range, () => onRange(true)),
    ],
  );

  Widget _word(String label, bool on, VoidCallback onTap) => Press(
    onPressed: on ? null : onTap,
    hitSlop: 10,
    semanticLabel: label,
    builder: (context, pressed) => Text(
      label,
      style: DsStyle.ui(
        DsText.eyebrow,
        color: on ? Ds.soft : Ds.accent400,
        weight: on ? FontWeight.w600 : FontWeight.w400,
      ),
    ),
  );
}

/// Before the book's first reading: what it shows, and the press that reads it.
class _FirstRead extends StatelessWidget {
  const _FirstRead({required this.running, required this.step, required this.error, required this.onRead});
  final bool running;
  final String? step;
  final String? error;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Where is everyone?', style: DsStyle.prose(DsText.title)),
      const SizedBox(height: 6),
      Text(
        'Your chapters are read once to find where each one leaves your characters, then shown on this map.',
        style: DsStyle.ui(DsText.body, color: Ds.mid),
      ),
      const SizedBox(height: 16),
      if (running)
        Text(
          step ?? 'Finding the places in your book…',
          style: DsStyle.prose(const DsStep(16, 22), color: Ds.accent300).copyWith(fontStyle: FontStyle.italic),
        )
      else
        GkButton(label: 'Read my chapters', onPressed: onRead, wide: true),
      if (error != null) ...[
        const SizedBox(height: 10),
        Text(error!, style: DsStyle.ui(DsText.ui, color: Ds.attention300)),
      ],
    ],
  );
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Text(
      text,
      style: DsStyle.prose(const DsStep(16, 22), color: Ds.low).copyWith(fontStyle: FontStyle.italic),
    ),
  );
}
