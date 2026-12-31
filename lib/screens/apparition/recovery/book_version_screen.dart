import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/versions.dart';
import '../../../ui/room_bar_action.dart';
import 'old_text.dart';
import 'recovery_card.dart';
import 'recovery_list.dart';
import 'recovery_page.dart';
import 'restore_footer.dart';

/// One tagged version of the book: its chapters in order, each opening to be
/// read, and the restore under them.
class BookVersionScreen extends ConsumerWidget {
  const BookVersionScreen({super.key, required this.projectId, required this.version, required this.onRestore, required this.onDelete});

  final String projectId;
  final ProjectVersion version;
  final Future<void> Function() onRestore;
  final void Function(BuildContext context) onDelete;

  void _read(BuildContext context, ProjectVersionChapter chapter) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RecoveryPage(
        title: titleOf(chapter.filename),
        subtitle: wordsLabel(chapter.wordCount),
        body: OldText(chapter.content),
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = projectVersionChaptersProvider((projectId: projectId, versionId: version.id));
    return RecoveryPage(
      title: version.name,
      subtitle: savedMoment(version.createdAt),
      trailing: RoomBarAction(
        icon: LucideIcons.trash2,
        semanticLabel: 'Delete this version',
        onPressed: () => onDelete(context),
      ),
      body: RecoveryList<ProjectVersionChapter>(
        read: ref.watch(provider),
        failed: 'The version would not open',
        empty: 'This version has no chapters.',
        emptyDetail: 'The book was empty when it was kept.',
        lead: '${chaptersLabel(version.chapterCount)}, ${wordsLabel(version.wordCount)}.',
        onRetry: () => ref.invalidate(provider),
        itemBuilder: (context, chapter) => RecoveryCard(
          title: titleOf(chapter.filename),
          detail: [?chapter.folder, wordsLabel(chapter.wordCount)].join(' · '),
          opening: openingWords(chapter.content),
          onPressed: () => _read(context, chapter),
        ),
      ),
      footer: RestoreFooter(
        note: 'It comes back as a new draft. The one you are writing in is kept, and you can switch to it under Drafts.',
        onRestore: onRestore,
      ),
    );
  }
}
