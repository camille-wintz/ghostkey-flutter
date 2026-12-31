import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../server/jobs/progress_line.dart';
import '../../server/providers.dart';
import '../../ui/state_screen.dart';
import '../../veil/bible_import_run.dart';
import '../../veil/providers.dart';
import '../../veil/world_bible_run.dart';
import '../ectoplasm/ectoplasm_screen.dart';
import '../project/project_root.dart';
import '../project/room_entering.dart';
import 'add_entity_sheet.dart';
import 'bible_export_sheet.dart';
import 'duplicate_ask.dart';
import 'veil_actions_sheet.dart';
import 'veil_empty_state.dart';
import 'veil_home.dart';
import 'veil_home_bar.dart';
import 'veil_kind_screen.dart';
import 'veil_moves.dart';
import 'veil_roster.dart';
import 'veil_run_banner.dart';

/// Below this many words there is too little to read a world out of, so an empty
/// bible opens on its kinds rather than on the offer to analyze the book.
const _analyzeFromWords = 10000;

/// Veil: the world bible. It opens on a page of pictures, one for each kind of
/// card, with a search over all of them; a kind is a page pushed on top
/// ([VeilKindScreen]), and a card a page on top of that. The menu holds what
/// works on the bible as a whole, and the way to the maps in Ectoplasm.
class VeilScreen extends StatelessWidget {
  const VeilScreen({super.key});
  static const route = '/veil';

  @override
  Widget build(BuildContext context) => Entered(room: roomFor(RoomKey.veil), builder: (context) => const _VeilRoom());
}

class _VeilRoom extends ConsumerWidget {
  const _VeilRoom();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final room = roomFor(RoomKey.veil);
    void back() => Navigator.of(context).pop();

    // The downgrade-while-open case: the home locks the row, but a plan that
    // lapses with the room open is told here rather than shown a 403.
    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return StateScreen(message: 'Veil is part of $plan.', actionLabel: 'Back to project', onAction: back);
    }

    final bible = ref.watch(bibleProvider(projectId));
    final run = ref.watch(worldBibleRunProvider(projectId));
    final importing = ref.watch(bibleImportRunProvider(projectId));
    final project = ref.watch(projectProvider(projectId)).value;
    final generate = ref.watch(capabilityProvider(generateCapability));
    final hasChapters = project != null && chaptersInTree(project.chapters).isNotEmpty;

    void start(bool force) => startBibleRun(context, ref, projectId, force: force);

    void add([BibleEntityType? type, String name = '']) =>
        showAddEntitySheet(context, projectId: projectId, type: type, name: name);

    void openActions() => showVeilActions(
      context,
      onAdd: add,
      hasExtraction: bible.value?.hasExtraction ?? false,
      hasChapters: hasChapters,
      locked: !generate.granted,
      run: run,
      onRun: start,
      // Pushed over the bible, so back from the maps is Veil.
      onMaps: () => unawaited(Navigator.of(context).pushNamed(EctoplasmScreen.route)),
      onExport: () => unawaited(showBibleExport(context, projectId)),
    );

    // Only an empty bible asks how long the book is. A count that failed opens
    // the kinds, which offer the analysis too.
    final empty = bible.hasValue && bible.value!.entities.isEmpty;
    final length = empty ? ref.watch(projectWordCountProvider(projectId)) : null;
    final counting = length != null && !length.hasValue && !length.hasError;

    final Widget body;
    if (counting) {
      body = const StateScreen(spinner: true, message: 'Checking for a saved bible…');
    } else if ((length?.value ?? 0) >= _analyzeFromWords) {
      body = VeilEmptyState(running: run.running, onGenerate: () => start(false));
    } else if (bible.hasValue) {
      body = VeilHome(
        lead: DuplicateAsk(projectId: projectId),
        onKind: (type) => unawaited(
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => VeilKindScreen(type: type))),
        ),
        results: (query) => VeilRoster(
          projectId: projectId,
          bible: bible.value!,
          types: BibleEntityType.values,
          search: query,
          hasChapters: hasChapters,
          running: run.running,
          onGenerate: () => start(false),
          onAdd: add,
          onUnhide: (entity) => unhideEntity(context, ref, projectId, entity),
        ),
      );
    } else if (bible.isLoading) {
      body = const StateScreen(spinner: true, message: 'Checking for a saved bible…');
    } else {
      body = StateScreen(
        message: 'Could not load the world bible.',
        detail: messageFor(bible.error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(bibleProvider(projectId)),
        secondaryActionLabel: 'Back to project',
        onSecondaryAction: back,
      );
    }

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            VeilHomeBar(
              book: project?.project.displayTitle ?? 'Project',
              onBack: back,
              onMore: bible.hasValue ? openActions : null,
            ),
            if (run.running || run.error != null)
              VeilRunBanner(
                state: run,
                onDismiss: () => ref.read(worldBibleRunProvider(projectId).notifier).dismissError(),
              ),
            if (importing.running || importing.error != null)
              VeilRunBanner(
                state: WorldBibleRunState(
                  running: importing.running,
                  progress: progressLine(importing.progress),
                  error: importing.error,
                ),
                note: 'From the bible you imported. Its cards appear here as they are filed.',
                onDismiss: () => ref.read(bibleImportRunProvider(projectId).notifier).dismissError(),
              ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
