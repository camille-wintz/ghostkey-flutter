import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/words.dart';
import '../../../recovery/open_chapter.dart';
import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/versions.dart';
import 'old_text.dart';
import 'recovery_card.dart';
import 'recovery_list.dart';
import 'recovery_page.dart';
import 'restore_footer.dart';

/// The open chapter's earlier versions, over the editor holding it. One opens
/// to be read; restoring it goes through [open], and lands back on the page.
class ChapterVersionsScreen extends ConsumerWidget {
  const ChapterVersionsScreen({
    super.key,
    required this.projectId,
    required this.documentId,
    required this.title,
    required this.open,
  });

  final String projectId;
  final String documentId;
  final String title;
  final OpenChapter open;

  Future<void> _read(BuildContext context, ChapterVersion version) async {
    // The version the page already is has nothing to restore.
    final same = version.content == open.text;
    final restored = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RecoveryPage(
          title: savedMoment(version.createdAt),
          subtitle: wordsLabel(version.wordCount),
          body: OldText(version.content),
          footer: same
              ? null
              : RestoreFooter(
                  note: 'The page as it is now is kept as a version, so you can come back to it.',
                  onRestore: () => open.restore(version.content),
                ),
        ),
      ),
    );
    if (restored == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chapterVersionsProvider((projectId: projectId, documentId: documentId));
    final now = countWords(open.text);
    return RecoveryPage(
      title: 'Earlier versions',
      subtitle: title,
      body: RecoveryList<ChapterVersion>(
        read: ref.watch(provider),
        failed: 'The versions would not open',
        empty: 'No earlier versions yet.',
        emptyDetail: 'One is kept each time the chapter has changed by a hundred words or so.',
        lead: 'This chapter as it was, newest first.',
        onRetry: () => ref.invalidate(provider),
        itemBuilder: (context, version) => RecoveryCard(
          title: savedMoment(version.createdAt),
          detail: version.content == open.text
              ? '${wordsLabel(version.wordCount)} · the page as it is now'
              : '${wordsLabel(version.wordCount)} · ${againstNow(version.wordCount, now)}',
          opening: openingWords(version.content),
          onPressed: () => _read(context, version),
        ),
      ),
    );
  }
}
