import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../rooms/icons.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../server/providers.dart';
import '../../ui/book_bar.dart';
import '../../ui/room_bar_action.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../veil/providers.dart';
import '../../veil/world_bible_run.dart';
import '../project/project_root.dart';
import 'add_entity_sheet.dart';
import 'veil_kind_empty.dart';
import 'veil_moves.dart';
import 'veil_roster.dart';
import 'veil_run_banner.dart';

/// One kind of card, pushed from its picture on Veil's front page: the roster
/// of that kind and a plus that adds one, or [VeilKindEmpty] before the first.
class VeilKindScreen extends ConsumerWidget {
  const VeilKindScreen({super.key, required this.type});
  final BibleEntityType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final bible = ref.watch(bibleProvider(projectId)).value;
    final run = ref.watch(worldBibleRunProvider(projectId));
    final project = ref.watch(projectProvider(projectId)).value;

    final hasChapters = project != null && chaptersInTree(project.chapters).isNotEmpty;
    // A hidden card counts: its kind's page is where it is brought back from.
    final empty = bible != null && !bible.entities.any((e) => e.type == type);

    void back() => Navigator.of(context).pop();
    void generate() => startBibleRun(context, ref, projectId);
    void add([BibleEntityType? kind, String name = '']) =>
        showAddEntitySheet(context, projectId: projectId, type: kind ?? type, name: name);

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (empty)
              BookBar(
                book: project?.project.displayTitle ?? 'Project',
                mark: RoomMark.veil,
                onBack: back,
                backLabel: 'Back to Veil',
              )
            else
              RoomTitleBar(
                title: type.plural,
                onBack: back,
                backLabel: 'Back to Veil',
                trailing: RoomBarAction(
                  icon: LucideIcons.plus,
                  onPressed: add,
                  semanticLabel: 'Add ${type.label.toLowerCase()}',
                ),
              ),
            if (run.running || run.error != null)
              VeilRunBanner(
                state: run,
                onDismiss: () => ref.read(worldBibleRunProvider(projectId).notifier).dismissError(),
              ),
            Expanded(
              child: bible == null
                  ? const StateScreen(spinner: true, message: 'Opening…')
                  : empty
                  ? VeilKindEmpty(
                      type: type,
                      hasChapters: hasChapters,
                      running: run.running,
                      onGenerate: generate,
                      onAdd: add,
                    )
                  : VeilRoster(
                      projectId: projectId,
                      bible: bible,
                      types: [type],
                      hasChapters: hasChapters,
                      running: run.running,
                      onGenerate: generate,
                      onAdd: add,
                      onUnhide: (entity) => unhideEntity(context, ref, projectId, entity),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
