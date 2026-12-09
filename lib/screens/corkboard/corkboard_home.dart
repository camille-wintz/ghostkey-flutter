import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/capability.dart';
import '../../corkboard/providers.dart';
import '../../ds/tokens.dart';
import '../../server/corkboard/api.dart';
import '../../server/dto/corkboard.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/button.dart';
import '../../ui/lock_notice.dart';
import '../../ui/name_sheet.dart';
import '../../ui/notice_modal.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'board_hero.dart';
import 'board_row.dart';
import 'board_screen.dart';
import 'research_run_screen.dart';
import 'research_start_screen.dart';

/// The room's first page: the board last worked on, large, then the rest,
/// and any research waiting on the author.
class CorkboardHome extends ConsumerWidget {
  const CorkboardHome({super.key, required this.projectId});
  final String projectId;

  void _openBoard(BuildContext context, String boardId) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BoardScreen(projectId: projectId, boardId: boardId),
    ),
  );

  void _openRun(BuildContext context, String runId) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ResearchRunScreen(projectId: projectId, runId: runId),
    ),
  );

  Future<void> _newBoard(BuildContext context, WidgetRef ref) async {
    final name = await showNameSheet(
      context,
      eyebrow: 'New board',
      current: '',
      action: 'Make the board',
      placeholder: 'Name it',
    );
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      final board = await createBoard(projectId, name.trim());
      ref.invalidate(boardsProvider(projectId));
      if (context.mounted) _openBoard(context, board.id);
    } catch (e) {
      if (!context.mounted) return;
      final taken = e is ServerError && e.status == 409;
      await showNoticeModal(
        context,
        eyebrow: 'New board',
        title: taken ? 'A board already has that name' : 'The board was not made',
        action: 'OK',
        children: [UiText(taken ? 'Give this one another name.' : messageFor(e), color: Ds.mid)],
      );
    }
  }

  void _research(BuildContext context, WidgetRef ref) {
    final gate = ref.read(capabilityProvider('corkboard.research'));
    if (!gate.granted) return explainLock(context, gate, 'Research');
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ResearchStartScreen(projectId: projectId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(projectId)).value;
    final boards = ref.watch(boardsProvider(projectId));
    final runs = ref.watch(researchRunsProvider(projectId)).value ?? const <ResearchRun>[];
    final gathering = ref.watch(researchSourcesRunProvider(projectId)).running;
    final waiting = runs.where((r) => r.boardId == null && r.sources.isNotEmpty).toList();

    final Widget body;
    if (boards.isLoading && !boards.hasValue) {
      body = const StateScreen(spinner: true, message: 'Opening the boards…');
    } else if (boards.hasError && !boards.hasValue) {
      body = StateScreen(
        message: 'Could not load the boards.',
        detail: messageFor(boards.error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(boardsProvider(projectId)),
      );
    } else {
      final list = boards.value!;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 12, DsGeom.panelPad, 24),
        children: [
          if (gathering)
            BoardRow(
              title: 'Gathering the sources…',
              detail: 'Research · it keeps going if you leave',
              tone: Ds.accent,
              pulse: true,
              onOpen: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => ResearchStartScreen(projectId: projectId))),
            ),
          for (final r in waiting)
            BoardRow(
              title: r.prompt,
              detail: 'Research · ${r.keptCount} of ${r.sources.length} sources kept, ready to draw',
              tone: Ds.attention,
              onOpen: () => _openRun(context, r.id),
            ),
          if (gathering || waiting.isNotEmpty) const SizedBox(height: 20),
          if (list.isEmpty)
            _Empty(onResearch: () => _research(context, ref), onCreate: () => _newBoard(context, ref))
          else ...[
            BoardHero(projectId: projectId, board: list.first, onOpen: () => _openBoard(context, list.first.id)),
            if (list.length > 1) ...[
              const SizedBox(height: 28),
              const Eyebrow('Other boards'),
              const SizedBox(height: 10),
              for (final (i, b) in list.skip(1).indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BoardRow(
                    title: b.name,
                    detail: _researched(runs, b.id) ? 'Research' : 'Board',
                    tone: Ds.track(i),
                    onOpen: () => _openBoard(context, b.id),
                  ),
                ),
            ],
          ],
        ],
      );
    }

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          children: [
            RoomTitleBar(
              title: 'Ouija Board',
              subtitle: project == null
                  ? null
                  : Text(project.project.displayTitle, style: DsStyle.ui(DsText.ui, color: Ds.low)),
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(child: body),
            // An empty room's two doors are the page itself; the bar would repeat them.
            if (boards.value?.isEmpty != true)
              Padding(
                padding: const EdgeInsets.fromLTRB(DsGeom.panelPad, 8, DsGeom.panelPad, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: GkButton(
                        label: 'New board',
                        variant: ButtonVariant.outline,
                        wide: true,
                        leading: Icon(LucideIcons.plus, size: 16, color: Ds.soft),
                        onPressed: () => _newBoard(context, ref),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GkButton(
                        label: 'Research',
                        variant: ButtonVariant.outline,
                        wide: true,
                        leading: Icon(LucideIcons.search, size: 16, color: Ds.soft),
                        onPressed: () => _research(context, ref),
                      ),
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

bool _researched(List<ResearchRun> runs, String boardId) => runs.any((r) => r.boardId == boardId);

/// A room with no boards yet: its two ways in, as doors. Research leads — it
/// is the room's big thing — and a plain board follows.
class _Empty extends StatelessWidget {
  const _Empty({required this.onResearch, required this.onCreate});
  final VoidCallback onResearch;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Door(
          lead: true,
          icon: LucideIcons.search,
          title: 'Research',
          line: 'Ask a question; get the sources worth trusting, drawn into a board.',
          onOpen: onResearch,
        ),
        const SizedBox(height: 10),
        _Door(
          icon: LucideIcons.plus,
          title: 'Create a board',
          line: 'Pictures, stray lines, and the ideas wired between them.',
          onOpen: onCreate,
        ),
      ],
    ),
  );
}

/// One way in: a mark on a plate, what it is, a soft line, an arrow — the
/// project home's room card (room_row.dart), for an action instead of a room.
class _Door extends StatelessWidget {
  const _Door({required this.icon, required this.title, required this.line, required this.onOpen, this.lead = false});
  final IconData icon;
  final String title;
  final String line;
  final VoidCallback onOpen;
  final bool lead;

  @override
  Widget build(BuildContext context) {
    final plate = lead ? 64.0 : 52.0;
    final row = Row(
      children: [
        Container(
          width: plate,
          height: plate,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Ds.veilHi, borderRadius: BorderRadius.circular(17 / 60 * plate)),
          child: Icon(icon, size: lead ? 28 : 22, color: lead ? Ds.accent : Ds.soft),
        ),
        SizedBox(width: lead ? 16 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: lead
                    ? DsStyle.prose(const DsStep(22, 27), weight: FontWeight.w600)
                    : DsStyle.ui(const DsStep(17, 23), color: Ds.hi, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(line, style: DsStyle.ui(DsText.body, color: Ds.mid)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Icon(LucideIcons.arrowRight, size: lead ? 20 : 16, color: lead ? Ds.accent : Ds.low),
      ],
    );
    final padding = lead ? const EdgeInsets.fromLTRB(14, 16, 18, 16) : const EdgeInsets.fromLTRB(10, 12, 14, 12);
    return lead
        ? LitSurface(onPressed: onOpen, semanticLabel: title, padding: padding, child: row)
        : Surface(onPressed: onOpen, semanticLabel: title, padding: padding, child: row);
  }
}
