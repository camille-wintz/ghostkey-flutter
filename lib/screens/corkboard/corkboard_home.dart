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
import '../../ui/text.dart';
import 'ask_board.dart';
import 'board_hero.dart';
import 'board_landing.dart';
import 'board_row.dart';
import 'board_screen.dart';
import 'research_run_screen.dart';
import 'research_start_screen.dart';

/// The room's first page: the board last worked on, large, then the rest,
/// and any research waiting on the author. Before the first of either it is
/// [BoardLanding].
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

  void _research(BuildContext context, WidgetRef ref, {String question = ''}) {
    final gate = ref.read(capabilityProvider('corkboard.research'));
    if (!gate.granted) return explainLock(context, gate, 'Research');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResearchStartScreen(projectId: projectId, question: question),
      ),
    );
  }

  Future<bool> _ask(BuildContext context, WidgetRef ref, String question) => askBoard(
    context,
    ref,
    projectId: projectId,
    question: question,
    onEmptyBook: (question) => _research(context, ref, question: question),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(projectId)).value;
    final boards = ref.watch(boardsProvider(projectId));
    final research = ref.watch(researchRunsProvider(projectId));
    final runs = research.value ?? const <ResearchRun>[];
    final gathering = ref.watch(researchSourcesRunProvider(projectId)).running;
    final waiting = runs.where((r) => r.boardId == null && r.sources.isNotEmpty).toList();

    final noBoards = boards.value?.isEmpty ?? false;
    if (noBoards && (research.hasValue || research.hasError) && !gathering && waiting.isEmpty) {
      return Scaffold(
        backgroundColor: Ds.void_,
        body: BoardLanding(
          book: project?.project.displayTitle,
          onResearch: () => _research(context, ref),
          onNewBoard: () => _newBoard(context, ref),
          onBack: () => Navigator.of(context).pop(),
          onAsk: (question) => _ask(context, ref, question),
        ),
      );
    }

    final Widget body;
    if ((boards.isLoading && !boards.hasValue) || (noBoards && research.isLoading && !research.hasValue)) {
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
          if (list.isNotEmpty) ...[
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
