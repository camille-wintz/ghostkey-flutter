import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/versions.dart';
import '../server/projects/recovery.dart';

// The history reads. autoDispose, so each visit asks again: every version
// carries its text, and a list left from an hour ago is missing the last hour.

final chapterVersionsProvider = FutureProvider.autoDispose
    .family<List<ChapterVersion>, ({String projectId, String documentId})>(
      (ref, key) => listChapterVersions(key.projectId, key.documentId),
    );

final projectVersionsProvider = FutureProvider.autoDispose.family<List<ProjectVersion>, String>(
  (ref, projectId) => listProjectVersions(projectId),
);

final projectVersionChaptersProvider = FutureProvider.autoDispose
    .family<List<ProjectVersionChapter>, ({String projectId, String versionId})>(
      (ref, key) => getProjectVersionChapters(key.projectId, key.versionId),
    );

final deletedChaptersProvider = FutureProvider.autoDispose.family<List<DeletedChapter>, String>(
  (ref, projectId) => listDeletedChapters(projectId),
);

final deletedChapterTextProvider = FutureProvider.autoDispose
    .family<String, ({String projectId, String documentId})>(
      (ref, key) => readDeletedChapter(key.projectId, key.documentId),
    );
