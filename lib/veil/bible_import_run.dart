import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/providers.dart';
import '../server/jobs/job_run.dart';
import 'providers.dart';

/// The author's own world bible being filed into the series' cards, watched
/// from Veil. The import is started elsewhere — the shelf, or the desk — so
/// this only ever attaches to one.
class BibleImportRun extends JobRun {
  BibleImportRun(this.projectId) : super((projectId: projectId, kind: 'bible_import', subject: null));
  final String projectId;

  @override
  JobRunState build() {
    // The cards commit in batches, and each batch is a step of the progress.
    listenSelf((previous, next) {
      if (next.running && next.progress?.fraction != previous?.progress?.fraction) {
        ref.invalidate(bibleProvider(projectId));
      }
    });
    return super.build();
  }

  @override
  void onLanded() {
    ref.invalidate(bibleProvider(projectId));
    // Pictures the file carried leave a conversation that asks about them.
    ref.invalidate(chatSessionsProvider(projectId));
  }
}

final bibleImportRunProvider = NotifierProvider.autoDispose.family<BibleImportRun, JobRunState, String>(
  BibleImportRun.new,
);
