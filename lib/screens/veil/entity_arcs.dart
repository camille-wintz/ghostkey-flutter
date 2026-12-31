import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../ds/tokens.dart';
import '../../mara/plots.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/plots.dart';
import '../../server/jobs/job_run.dart';
import '../../server/providers.dart';
import '../../ui/button.dart';
import '../../ui/job_running.dart';
import '../../ui/lock_notice.dart';
import '../../ui/page_notice.dart';
import '../../ui/progress_line.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../veil/arc_run.dart';
import '../../veil/arcs.dart';
import '../../veil/roster.dart';
import 'arc_book_section.dart';
import 'arc_start.dart';
import 'veil_section.dart';

/// A character's arc in each book of the series. It lives in Mara, an outline
/// or a board like any other plot there, and the card's page shows it. With
/// none yet, Mara can trace one from the book, and another is offered while a
/// book of the series has none. Nothing is drawn until every book has
/// answered, nor where there is no arc and no book long enough to have one.
/// The desk's `BibleEntityArcs`, the phone web's `EntityArcs.tsx`.
class EntityArcsBand extends ConsumerStatefulWidget {
  const EntityArcsBand({super.key, required this.projectId, required this.entity});
  final String projectId;
  final BibleEntity entity;

  @override
  ConsumerState<EntityArcsBand> createState() => _EntityArcsBandState();
}

class _EntityArcsBandState extends ConsumerState<EntityArcsBand> with AutomaticKeepAliveClientMixin {
  final _folded = <String>{};
  String? _pickedBook;

  // The page is a lazy list: scrolled away, the band would forget the beat
  // being read and what a run said when it failed.
  @override
  bool get wantKeepAlive => true;

  ArcRunKey _run(String bookId) => (projectId: bookId, entityId: widget.entity.id);

  void _start(String bookId, PlotMode mode) {
    final gate = ref.read(capabilityProvider(findPlotCapability));
    if (!gate.granted) return explainLock(context, gate, 'Find plot');
    // One failure is said at a time, the newest.
    for (final book in arcBooks(widget.entity, widget.projectId)) {
      ref.read(arcRunProvider(_run(book.projectId)).notifier).dismissError();
    }
    ref.read(arcRunProvider(_run(bookId)).notifier).trace(widget.entity.name, mode);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final books = arcBooks(widget.entity, widget.projectId);
    final arcs = EntityArcs.of(
      entity: widget.entity,
      projectId: widget.projectId,
      plots: {for (final b in books) b.projectId: ref.watch(plotsProvider(b.projectId))},
      words: {for (final b in books) b.projectId: ref.watch(projectWordCountProvider(b.projectId))},
    );
    final runs = [for (final b in books) ref.watch(arcRunProvider(_run(b.projectId)))];
    for (final book in books) {
      ref.listen<JobRunState>(arcRunProvider(_run(book.projectId)), (_, next) {
        if (next.denial case final denial?) explainDenial(context, denial, 'Find plot');
      });
    }

    final running = runs.where((r) => r.running).firstOrNull;
    // A refused plan has said its piece in a notice.
    final error = runs.where((r) => r.error != null && r.denial == null).firstOrNull?.error;
    final open = arcs.open;
    final empty = arcs.groups.isEmpty;
    if (running == null && error == null) {
      if (!arcs.ready) return const SizedBox.shrink();
      if (empty && open.isEmpty && arcs.failed.isEmpty) return const SizedBox.shrink();
    }

    final Widget? ask;
    if (running != null) {
      ask = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProgressLine(jobProgressLine(running.progress, 'Mara is reading the arc from the book')),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: UiText(
              "You can leave this page. The arc will be here when it's read.",
              step: DsText.ui,
              color: Ds.low,
            ),
          ),
        ],
      );
    } else if (open.isNotEmpty) {
      final picked = open.where((b) => b.projectId == _pickedBook).firstOrNull ?? open.first;
      ask = ArcStart(
        books: open,
        picked: picked,
        onBook: (book) => setState(() => _pickedBook = book.projectId),
        onStart: (mode) => _start(picked.projectId, mode),
        disabled: arcs.rereading,
      );
    } else {
      ask = null;
    }

    return Padding(
      // The page's gap between sections, the band's own so that a band with
      // nothing to draw leaves none.
      padding: const EdgeInsets.only(bottom: 32),
      child: VeilSection(
        title: 'Arc',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final group in arcs.groups)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ArcBookSection(
                  key: ValueKey(group.book.projectId),
                  group: group,
                  here: group.book.projectId == widget.projectId,
                  folded: _folded.contains(group.book.projectId),
                  onToggle: () => setState(() {
                    if (!_folded.remove(group.book.projectId)) _folded.add(group.book.projectId);
                  }),
                ),
              ),
            if (ask != null)
              if (empty)
                Surface(
                  // The progress line carries its own side margins.
                  padding: running == null ? const EdgeInsets.all(20) : const EdgeInsets.fromLTRB(0, 8, 0, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (running == null) ...[
                        Text(
                          'No arc yet. Mara can trace how ${titleCase(widget.entity.name)} changes across the book, as an outline or as cards.',
                          style: DsStyle.prose(DsText.prose, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 18),
                      ],
                      ask,
                    ],
                  ),
                )
              else ...[
                const SizedBox(height: 8),
                if (running == null) ...[
                  UiText('Trace another arc', step: DsText.ui, color: Ds.low),
                  const SizedBox(height: 10),
                ],
                ask,
              ],
            if (error != null && running == null) ...[const SizedBox(height: 12), PageNotice(error, error: true)],
            if (arcs.failed.isNotEmpty) ...[
              const SizedBox(height: 12),
              UiText(
                arcs.failed.length == books.length
                    ? "The arcs couldn't be read just now."
                    : "Some books' arcs couldn't be read just now.",
                color: Ds.mid,
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: GkButton(
                  label: 'Try again',
                  variant: ButtonVariant.outline,
                  onPressed: () => refreshArcLists(ref, arcs.failed),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
