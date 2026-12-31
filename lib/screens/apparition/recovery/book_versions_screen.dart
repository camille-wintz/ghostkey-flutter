import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/versions.dart';
import '../../../server/errors.dart';
import '../../../server/projects/recovery.dart';
import '../../../server/providers.dart';
import '../../../store/active_project.dart';
import '../../../ui/add_button.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/name_sheet.dart';
import '../nav/chapter_nav_state.dart';
import '../room_alert.dart';
import 'book_version_screen.dart';
import 'recovery_card.dart';
import 'recovery_list.dart';
import 'recovery_page.dart';

/// The whole book at the moments the author tagged. The + tags it as it is
/// now; a version opens to be read, restored or deleted.
class BookVersionsScreen extends ConsumerWidget {
  const BookVersionsScreen({super.key, required this.state});
  final ChapterNavState state;

  String get _projectId => state.projectId;

  Future<void> _tag(BuildContext context, WidgetRef ref) async {
    final name = await showNameSheet(
      context,
      eyebrow: 'Keep this version',
      current: '',
      action: 'Keep',
      message: 'The whole book as it is now, to come back to.',
      placeholder: 'Before the big rewrite',
      maxLength: 120,
    );
    if (name == null || !context.mounted) return;
    await _guard(context, () async {
      await createProjectVersion(_projectId, name);
      ref.invalidate(projectVersionsProvider(_projectId));
    }, 'Could not keep this version');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, ProjectVersion version) async {
    final sure = await showConfirmSheet(
      context,
      eyebrow: 'Delete version',
      title: 'Delete "${version.name}"?',
      message: 'The book you are writing is not touched. The version cannot be brought back.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      destructive: true,
    );
    if (!sure || !context.mounted) return;
    await _guard(context, () async {
      await deleteProjectVersion(_projectId, version.id);
      ref.invalidate(projectVersionsProvider(_projectId));
      if (context.mounted) Navigator.of(context).pop();
    }, 'Could not delete the version');
  }

  Future<void> _read(BuildContext context, WidgetRef ref, ProjectVersion version) async {
    final restored = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookVersionScreen(
          projectId: _projectId,
          version: version,
          onDelete: (page) => _delete(page, ref, version),
          onRestore: () async {
            await restoreProjectVersion(_projectId, version.id);
            // Another draft, so other documents: nothing read for the last
            // one, and no chapter last open in it, still stands.
            ref.read(activeProjectProvider.notifier).setActiveChapter(null);
            state.treeReplaced();
            ref.invalidate(projectWordCountProvider(_projectId));
            ref.invalidate(projectPlanProvider(_projectId));
          },
        ),
      ),
    );
    // Back to the chapters, which are now the version's.
    if (restored == true && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _guard(BuildContext context, Future<void> Function() write, String title) async {
    try {
      await write();
    } catch (e) {
      if (context.mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = projectVersionsProvider(_projectId);
    return RecoveryPage(
      title: 'Book versions',
      trailing: AddButton(semanticLabel: 'Keep this version', onPressed: () => _tag(context, ref)),
      body: RecoveryList<ProjectVersion>(
        read: ref.watch(provider),
        failed: 'The versions would not open',
        empty: 'No versions kept yet.',
        emptyDetail: 'Press + to keep the whole book as it is now, before a change you may want to undo.',
        lead: 'The whole book, as it was each time you kept it.',
        onRetry: () => ref.invalidate(provider),
        itemBuilder: (context, version) => RecoveryCard(
          title: version.name,
          detail: [
            savedMoment(version.createdAt),
            chaptersLabel(version.chapterCount),
            wordsLabel(version.wordCount),
          ].join(' · '),
          onPressed: () => _read(context, ref, version),
        ),
      ),
    );
  }
}
