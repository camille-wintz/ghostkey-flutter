import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/jobs/job_run.dart';
import '../server/providers.dart';
import 'providers.dart';

/// Which of Wisp's runs: its job kind, and the subject its running slot is
/// keyed on (the analysis, for `book_analysis`; none otherwise).
typedef WispRunKey = JobRunKey;

/// [analysis] is the wire id: an [AnalysisId]'s.
WispRunKey analysisRunKey(String projectId, String analysis) =>
    (projectId: projectId, kind: 'book_analysis', subject: analysis);

WispRunKey outlineRunKey(String projectId) => (projectId: projectId, kind: 'reverse_outline', subject: null);

/// [chapter] (a document id) is a single-chapter check, its own slot.
WispRunKey continuityRunKey(String projectId, {String? chapter}) =>
    (projectId: projectId, kind: 'continuity', subject: chapter);

/// One of Wisp's runs for a project, refreshing the page's read when it
/// lands. The reverse outline's run is tagged with the length it makes.
class WispRun extends JobRun {
  WispRun(super.key);

  @override
  Duration get patience => switch (key.kind) {
    'continuity' => const Duration(hours: 3),
    'book_analysis' => const Duration(minutes: 90),
    _ => const Duration(hours: 1),
  };

  @override
  void onLanded() {
    ref.invalidate(wispJobsProvider(key.projectId));
    ref.invalidate(quotaProvider);
    switch (key.kind) {
      case 'book_analysis':
        if (key.subject case final analysis?) {
          ref.invalidate(analysisProvider((projectId: key.projectId, analysis: analysis)));
        }
        // The critiques are read per chapter; which one landed, the job
        // snapshot does not say, so every scope is read again.
        ref.invalidate(critiqueProvider);
        ref.invalidate(critiquePagesProvider);
        ref.invalidate(critiqueEstimateProvider);
      case 'reverse_outline':
        ref.invalidate(outlineProvider(key.projectId));
      case 'continuity':
        ref.invalidate(continuityProvider((projectId: key.projectId, chapter: key.subject)));
        ref.invalidate(continuityEstimateProvider);
    }
  }
}

final wispRunProvider = NotifierProvider.autoDispose.family<WispRun, JobRunState, WispRunKey>(WispRun.new);
