import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/timelines.dart';
import '../server/jobs/api.dart';
import '../server/jobs/job_run.dart';
import '../server/providers.dart';
import 'providers.dart';

// Find timelines, as the desk's `useFindTimelines`: the `timelines_from_book`
// job in two steps — `candidates` lists the timelines the book could fill,
// `lay_out` fills the one the author picked. Both are paid at what they spend.

const String findTimelinesKind = 'timelines_from_book';

/// The list the newest finished Find made, kept on its job row until the next
/// Find; null before there is one.
final foundTimelinesProvider = FutureProvider.autoDispose.family<List<TimelineCandidate>?, String>((
  ref,
  projectId,
) async {
  final jobs = await listJobs(projectId);
  final found = jobs.where((j) => j.kind == findTimelinesKind && j.subject == 'candidates' && !j.isRunning);
  for (final job in found) {
    final list = TimelineCandidate.listFrom(job.result);
    if (list != null) return list;
  }
  return null;
});

/// Whether the author is asked when the story starts before a timeline goes
/// on: nothing in the series is dated yet, and every clock counts from it.
bool asksStoryStart(List<Timeline> timelines) => !timelines.any((t) => t.points.any((p) => p.at != null));

/// Find: list the timelines in the book. Over an unchanged book the server
/// hands the last list back at once; `force` asks for a new one.
class FindTimelinesRun extends JobRun {
  FindTimelinesRun(String projectId) : super((projectId: projectId, kind: findTimelinesKind, subject: 'candidates'));

  Future<void> find({bool force = false}) => start({'step': 'candidates', if (force) 'force': true});

  // Before the state settles: the room opens the list the moment it does, and
  // must read the new one.
  @override
  void onFinished(Object? result) => ref.invalidate(foundTimelinesProvider(key.projectId));

  @override
  void onLanded() {
    ref.invalidate(foundTimelinesProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final findTimelinesRunProvider = NotifierProvider.autoDispose.family<FindTimelinesRun, JobRunState, String>(
  FindTimelinesRun.new,
);

/// Lay one found timeline out. Its run's `tag` is the pick, for the room to
/// turn to the timeline it made.
class AddTimelineRun extends JobRun {
  AddTimelineRun(String projectId) : super((projectId: projectId, kind: findTimelinesKind, subject: 'lay_out'));

  /// [storyStart] is the author's own words for a date; the server reads them.
  Future<void> add(TimelineCandidate pick, {String? storyStart}) =>
      start({'step': 'lay_out', 'pick': pick.raw, 'story_start': ?storyStart}, tag: pick);

  // Before the state settles: the room reads the new list the moment it does.
  @override
  void onFinished(Object? result) => ref.invalidate(timelinesProvider);

  // A lay-out writes as it goes, so one that broke may have left events too.
  @override
  void onLanded() {
    ref.invalidate(timelinesProvider);
    ref.invalidate(foundTimelinesProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final addTimelineRunProvider = NotifierProvider.autoDispose.family<AddTimelineRun, JobRunState, String>(
  AddTimelineRun.new,
);
