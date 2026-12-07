import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../corkboard/providers.dart';
import '../../corkboard/source_words.dart';
import '../../ds/tokens.dart';
import '../../server/corkboard/api.dart';
import '../../server/dto/corkboard.dart';
import '../../server/errors.dart';
import '../../ui/button.dart';
import '../../ui/job_running.dart';
import '../../ui/press.dart';
import '../../ui/room_back_button.dart';
import '../../ui/state_screen.dart';
import '../../ui/text.dart';
import 'board_screen.dart';
import 'source_card.dart';

/// One research run's sources: keep or drop each with a tap, what the
/// researcher left out folded away with its reasons, then draw the board.
class ResearchRunScreen extends ConsumerStatefulWidget {
  const ResearchRunScreen({super.key, required this.projectId, required this.runId});
  final String projectId;
  final String runId;

  @override
  ConsumerState<ResearchRunScreen> createState() => _ResearchRunScreenState();
}

class _ResearchRunScreenState extends ConsumerState<ResearchRunScreen> {
  /// The author's taps not yet read back from the server.
  final Map<String, bool> _kept = {};
  bool _showLeftOut = false;

  ({String projectId, String runId}) get _key => (projectId: widget.projectId, runId: widget.runId);

  Future<void> _toggle(ResearchSource s) async {
    final next = !(_kept[s.id] ?? s.kept);
    setState(() => _kept[s.id] = next);
    try {
      await patchResearchKept(widget.projectId, widget.runId, {s.id: next});
      ref.invalidate(researchRunProvider(_key));
    } catch (e) {
      if (!mounted) return;
      setState(() => _kept.remove(s.id));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(messageFor(e))));
    }
  }

  void _openBoard(String boardId) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => BoardScreen(projectId: widget.projectId, boardId: boardId),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(researchRunProvider(_key));
    final drawing = ref.watch(researchBoardRunProvider(_key));
    final credits = ref
        .watch(
          jobEstimateProvider((projectId: widget.projectId, kind: 'research_board', params: 'run_id=${widget.runId}')),
        )
        .value;
    ref.listen(researchBoardRunProvider(_key), (was, now) {
      if (was?.running == true && !now.running && now.error == null) {
        final boardId = ref.read(researchBoardRunProvider(_key).notifier).landedOn;
        if (boardId != null) _openBoard(boardId);
      }
    });

    final Widget body;
    if (run.isLoading && !run.hasValue) {
      body = const StateScreen(spinner: true, message: 'Opening the research…');
    } else if (run.hasError && !run.hasValue) {
      body = StateScreen(
        message: 'This research is no longer here.',
        detail: messageFor(run.error),
        actionLabel: 'Back',
        onAction: () => Navigator.of(context).pop(),
      );
    } else if (drawing.running) {
      body = JobRunning(progress: drawing.progress, starting: 'Hanging the board');
    } else {
      final r = run.value!;
      final shown = r.sources.where((s) => s.verdict != 'drop').toList();
      final leftOut = r.sources.where((s) => s.verdict == 'drop').toList();
      final kept = r.sources.where((s) => _kept[s.id] ?? s.kept).length;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandTitle('Sources'),
                const SizedBox(height: 6),
                Text(
                  r.prompt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.ui, color: Ds.low),
                ),
                const SizedBox(height: 6),
                Text(
                  '$kept of ${r.sources.length} kept. Drop any you would rather the board left out.',
                  style: DsStyle.prose(const DsStep(16, 22), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          for (final s in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SourceCard(
                source: s,
                kept: _kept[s.id] ?? s.kept,
                onToggle: () => _toggle(s),
                onRead: () => launchUrl(Uri.parse(s.url), mode: LaunchMode.externalApplication),
              ),
            ),
          if (leftOut.isNotEmpty) ...[
            Press(
              onPressed: () => setState(() => _showLeftOut = !_showLeftOut),
              semanticLabel: 'What the researcher left out',
              builder: (context, _) => SizedBox(
                height: 48,
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Icon(_showLeftOut ? LucideIcons.chevronDown : LucideIcons.chevronRight, size: 16, color: Ds.mid),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        leftOut.length == 1
                            ? 'One the researcher left out'
                            : '${leftOut.length} the researcher left out',
                        style: DsStyle.ui(DsText.body, color: Ds.mid),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showLeftOut)
              for (final s in leftOut)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SourceCard(
                    source: s,
                    kept: _kept[s.id] ?? s.kept,
                    reason: sourceFlagsLine(s.flags),
                    onToggle: () => _toggle(s),
                    onRead: () => launchUrl(Uri.parse(s.url), mode: LaunchMode.externalApplication),
                  ),
                ),
          ],
          if (drawing.error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
              child: Text(drawing.error!, style: DsStyle.ui(DsText.body, color: Ds.attention300)),
            ),
        ],
      );
    }

    final r = run.value;
    final kept = r == null ? 0 : r.sources.where((s) => _kept[s.id] ?? s.kept).length;
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  RoomBackButton(semanticLabel: 'Back to boards', onPressed: () => Navigator.of(context).pop()),
                  Eyebrow('Research', color: Ds.accent),
                ],
              ),
            ),
            Expanded(child: body),
            if (r != null && !drawing.running)
              Padding(
                padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 8, DsGeom.panelPad, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (r.boardId != null) ...[
                      GkButton(label: 'Open the board', wide: true, onPressed: () => _openBoard(r.boardId!)),
                      const SizedBox(height: 10),
                    ],
                    GkButton(
                      label: r.boardId == null ? 'Draw the board' : 'Draw it again',
                      variant: r.boardId == null ? ButtonVariant.primary : ButtonVariant.outline,
                      wide: true,
                      disabled: kept == 0,
                      onPressed: () => ref.read(researchBoardRunProvider(_key).notifier).draw(),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      kept == 0
                          ? 'Keep a source first — the board is drawn from them.'
                          : '${credits == null ? '' : 'About $credits credits. '}Themes, facts a scene can use and pictures, wired together.',
                      textAlign: TextAlign.center,
                      style: DsStyle.ui(DsText.ui, color: Ds.low),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
