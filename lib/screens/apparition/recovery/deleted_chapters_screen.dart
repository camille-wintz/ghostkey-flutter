import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/versions.dart';
import '../../../server/projects/recovery.dart';
import '../../../server/providers.dart';
import '../nav/chapter_nav_state.dart';
import 'deleted_chapter_screen.dart';
import 'recovery_card.dart';
import 'recovery_list.dart';
import 'recovery_page.dart';

/// The book's deleted chapters. Restoring one puts it back at the end of the
/// draft it came from and stays here: a chapter lost is often one of several.
class DeletedChaptersScreen extends ConsumerWidget {
  const DeletedChaptersScreen({super.key, required this.state});
  final ChapterNavState state;

  Future<void> _read(BuildContext context, WidgetRef ref, DeletedChapter chapter) => Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => DeletedChapterScreen(
        projectId: state.projectId,
        chapter: chapter,
        onRestore: () async {
          await restoreDocument(state.projectId, chapter.id);
          state.treeReplaced();
          ref.invalidate(projectWordCountProvider(state.projectId));
          ref.invalidate(deletedChaptersProvider(state.projectId));
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deletedChaptersProvider(state.projectId);
    return RecoveryPage(
      title: 'Deleted chapters',
      body: RecoveryList<DeletedChapter>(
        read: ref.watch(provider),
        failed: 'The deleted chapters would not open',
        empty: 'Nothing has been deleted.',
        emptyDetail: 'A chapter you delete waits here, with its text.',
        lead: 'Every chapter you deleted, with its text.',
        onRetry: () => ref.invalidate(provider),
        itemBuilder: (context, chapter) => RecoveryCard(
          title: titleOf(chapter.filename),
          detail: [
            wordsLabel(chapter.wordCount),
            'deleted ${savedMoment(chapter.deletedAt).replaceFirst('Today', 'today').replaceFirst('Yesterday', 'yesterday')}',
            if (!chapter.draftIsActive) 'from ${chapter.draftName}',
          ].join(' · '),
          onPressed: () => _read(context, ref, chapter),
        ),
      ),
    );
  }
}
