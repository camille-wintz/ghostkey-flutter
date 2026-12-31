import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../snippets/placed_snippet.dart';
import '../../../ui/room_subtitle.dart';
import '../../../ui/room_title_bar.dart';
import '../../../ui/state_screen.dart';
import '../../project/project_root.dart';
import '../providers.dart';
import 'snippet_row.dart';

/// Every line the author kept from this book, newest first; each opens its
/// chapter at the passage.
class SnippetsScreen extends ConsumerWidget {
  const SnippetsScreen({super.key, required this.onOpen});
  final ValueChanged<PlacedSnippet> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final snippets = ref.watch(snippetsProvider(projectId));
    final project = ref.watch(projectProvider(projectId)).value;
    final placed = snippets.value == null || project == null
        ? null
        : placeSnippets(snippets.value!, chaptersInTree(project.chapters));

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoomTitleBar(
              title: 'Snippets',
              subtitle: RoomSubtitle(placed == null ? '—' : '${formatWords(placed.length)} kept'),
              backLabel: 'Back to the home',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: placed != null
                  ? ListView.separated(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, 32 + MediaQuery.paddingOf(context).bottom),
                      itemCount: placed.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => SnippetRow(placed: placed[i], onOpen: () => onOpen(placed[i])),
                    )
                  : snippets.hasError
                  ? StateScreen(
                      message: "Your snippets didn't load.",
                      detail: messageFor(snippets.error),
                      actionLabel: 'Try again',
                      onAction: () => ref.invalidate(snippetsProvider(projectId)),
                    )
                  : const StateScreen(spinner: true, message: 'Finding the lines you kept…'),
            ),
          ],
        ),
      ),
    );
  }
}
