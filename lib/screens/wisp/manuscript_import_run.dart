import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shelf/docx_import.dart';
import '../shelf/file_import.dart';
import '../../server/dto/media.dart';
import '../../server/errors.dart';
import '../../server/jobs/job_run.dart';
import '../../server/providers.dart';
import '../../wisp/providers.dart';
import 'starter_chapter.dart';

/// A manuscript coming into the book that is open, where the shelf's import
/// makes a book to hold it. The server adds its chapters after any already
/// there; the blank one a book starts on makes way for them.
class ManuscriptImportRun extends JobRun {
  ManuscriptImportRun(this.projectId) : super((projectId: projectId, kind: 'manuscript_import', subject: null));
  final String projectId;

  /// The file the last import could not read but its library could, for the
  /// chat to bring in. Read when the state settles.
  ChatHandoff? handoff;

  /// The chapters are in, and the book is being read again to show them.
  bool landed = false;

  /// The import ended on the server, well or not.
  bool _settled = false;

  /// The server turned the file away.
  bool _refused = false;

  /// Pick a manuscript and bring it in. Closing the picker says nothing. The
  /// run is kept alive to its end, so a book left meanwhile still refreshes.
  Future<void> bring() async {
    if (state.running) return;
    final link = ref.keepAlive();
    handoff = null;
    landed = false;
    _settled = false;
    _refused = false;
    dismissError();
    try {
      final file = await pickManuscript();
      if (file == null || !ref.mounted) return;
      String? starter;
      await follow(() async {
        starter = await clearStarter(projectId);
        try {
          return await sendManuscript(projectId, file);
        } on ServerError catch (e) {
          _refused = true;
          handoff = e.chatHandoff;
          rethrow;
        }
      });
      // Not for a run still going, or one never heard back from: its chapters
      // may yet land.
      if (starter case final id? when _refused || (_settled && !landed)) {
        await putStarterBack(projectId, id);
        if (ref.mounted) ref.invalidate(projectProvider(projectId));
      }
    } on ImportRefused catch (e) {
      if (ref.mounted) state = JobRunState(error: e.message);
    } finally {
      link.close();
    }
  }

  @override
  void onFinished(Object? result) => landed = true;

  @override
  void onLanded() {
    _settled = true;
    ref.invalidate(projectProvider(projectId));
    ref.invalidate(projectWordCountProvider(projectId));
    ref.invalidate(projectsProvider);
    ref.invalidate(wispJobsProvider(projectId));
    ref.invalidate(critiqueEstimateProvider);
    ref.invalidate(continuityEstimateProvider);
  }
}

final manuscriptImportRunProvider = NotifierProvider.autoDispose.family<ManuscriptImportRun, JobRunState, String>(
  ManuscriptImportRun.new,
);
