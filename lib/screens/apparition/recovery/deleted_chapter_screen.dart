import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/versions.dart';
import '../../../server/errors.dart';
import '../../../ui/state_screen.dart';
import 'old_text.dart';
import 'recovery_page.dart';
import 'restore_footer.dart';

/// One deleted chapter, to read before bringing it back.
class DeletedChapterScreen extends ConsumerWidget {
  const DeletedChapterScreen({super.key, required this.projectId, required this.chapter, required this.onRestore});

  final String projectId;
  final DeletedChapter chapter;
  final Future<void> Function() onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deletedChapterTextProvider((projectId: projectId, documentId: chapter.id));
    return RecoveryPage(
      title: titleOf(chapter.filename),
      subtitle: wordsLabel(chapter.wordCount),
      body: ref
          .watch(provider)
          .when(
            skipLoadingOnReload: true,
            loading: () => const StateScreen(spinner: true, message: 'Opening the chapter…'),
            error: (e, _) => StateScreen(
              message: 'The chapter would not open',
              detail: messageFor(e),
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(provider),
            ),
            data: OldText.new,
          ),
      footer: RestoreFooter(
        note: chapter.draftIsActive
            ? 'It goes back to the end of the book.'
            : 'It goes back to the end of ${chapter.draftName}, a draft you are not writing in now.',
        onRestore: onRestore,
      ),
    );
  }
}
