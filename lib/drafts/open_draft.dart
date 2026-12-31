import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/providers.dart';
import '../server/dto/projects.dart';
import '../server/projects/api.dart';
import '../server/providers.dart';
import '../store/active_project.dart';
import '../veil/album.dart';
import 'providers.dart';

/// Read the book again after its active draft changed, or may have. Resolves
/// with the book as the server has it, once every room would read the same;
/// throws while the server cannot be asked, and is safe to run again.
///
/// Nothing that names a chapter outlives this: chapter ids are all new, and
/// the open chapter is kept by its name, which another draft can also have.
Future<ProjectFull> readChangedBook(ProviderContainer container, String projectId) async {
  // First, so that a phone that goes offline now has no old chapters to open.
  await forgetHeldProject(projectId);
  final active = container.read(activeProjectProvider.notifier);
  if (container.read(activeProjectProvider).projectId == projectId) active.setActiveChapter(null);

  final book = await getProjectNow(projectId);

  // A provider keeps drawing its old value until the new one lands, so the
  // tree is waited for. The rooms' own reads go with their pages; these are
  // the ones that would stay.
  container.invalidate(projectProvider(projectId));
  final drawn = await container.read(projectProvider(projectId).future).timeout(const Duration(seconds: 30));
  if (drawn.project.activeDraftId != book.project.activeDraftId) {
    throw StateError('The book is still changing. Try again.');
  }
  container
    ..invalidate(projectWordCountProvider(projectId))
    ..invalidate(projectPlanProvider(projectId))
    ..invalidate(projectDraftsProvider(projectId))
    ..invalidate(chatSessionsProvider(projectId))
    ..invalidate(workPlansProvider(projectId))
    ..invalidate(chapterMomentsProvider)
    ..invalidate(projectsProvider);
  return drawn;
}
