import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/quota_refusals.dart';
import '../dto/jobs.dart';
import '../errors.dart';
import 'api.dart';
import 'run_job.dart';

/// Which run: its job kind, and the subject its running slot is keyed on
/// (null for a kind with one slot per project).
typedef JobRunKey = ({String projectId, String kind, String? subject});

class JobRunState {
  const JobRunState({this.running = false, this.progress, this.tag, this.error, this.denial});
  final bool running;

  /// What the job says it is doing, while it does it.
  final JobProgress? progress;

  /// What the caller said this run makes when it started it (a length, a
  /// board). Null when the run was found already going: a snapshot does not
  /// say.
  final Object? tag;

  /// Why the last run did not finish, in the author's words.
  final String? error;

  /// Set with [error] when the start was a 403 `plan_insufficient`, for a
  /// page that answers a refused plan with its padlock notice instead.
  final PlanDenial? denial;
}

/// One server job, watched from a page: start it, attach to one already
/// going, settle it, and say what its landing makes stale. The loop, the
/// deadline, the quota report and the wording of an unfinished run live
/// here once; a subclass names only its patience and what to re-read.
///
/// Opening a page attaches to a run already going on the server — started on
/// the desk, or before the author left the page — so the page shows the run
/// rather than offering to start a second one.
abstract class JobRun extends Notifier<JobRunState> {
  JobRun(this.key);
  final JobRunKey key;

  /// How long to keep watching — the kind's runtime cap, server-side.
  /// Running out stops the watching, never the job.
  Duration get patience => const Duration(hours: 1);

  /// What a landed run (finished, failed or cancelled) makes stale.
  void onLanded();

  /// A run that finished well, with what the job answered. Called before the
  /// state settles and before [onLanded]; for a page that goes where the
  /// result points.
  void onFinished(Object? result) {}

  /// Whether a start refused with `job_running` watches the run underway. False
  /// where that run may be for something else, and the refusal is said instead.
  bool get joins => true;

  /// A run this page started, as the server took it. Called even when the page
  /// has gone meanwhile.
  void onStarted(JobSnapshot job) {}

  /// The run a page opened now takes up: the one going in this slot. A finished
  /// row may be answered too; it settles at once.
  Future<JobSnapshot?> findRun() async => (await listJobs(
    key.projectId,
  )).where((j) => j.kind == key.kind && j.subject == key.subject && j.isRunning).firstOrNull;

  @override
  JobRunState build() {
    Future.microtask(_attach);
    return const JobRunState();
  }

  Future<void> _attach() async {
    try {
      final running = await findRun();
      if (running == null || !ref.mounted || state.running) return;
      await _watch(() async => awaitJob(key.projectId, running, _watcher()), null);
    } catch (_) {
      // Not finding a run to attach to is the page's ordinary state.
    }
  }

  /// Start a run with the kind's own `params`.
  Future<void> start(Map<String, dynamic> params, {Object? tag}) async {
    if (state.running) return;
    await _watch(
      () => runJobToCompletion(
        key.projectId,
        key.kind,
        params,
        _watcher(),
        subject: key.subject,
        join: joins,
        onStarted: onStarted,
      ),
      tag,
    );
  }

  /// Watch a run [send] starts by a route of its own rather than the jobs
  /// one — an upload. A refused send is said like a refused [start].
  Future<void> follow(Future<JobSnapshot> Function() send) async {
    if (state.running) return;
    await _watch(() async => awaitJob(key.projectId, await send(), _watcher()), null);
  }

  /// Wait for the run underway to save its main answer
  /// ([JobProgress.ready]) or to settle, whichever comes first. Returns at
  /// once when nothing runs.
  Future<void> untilReady() {
    bool waiting(JobRunState s) => s.running && !(s.progress?.ready ?? false);
    if (!waiting(state)) return Future.value();
    final reached = Completer<void>();
    void reach() {
      if (!reached.isCompleted) reached.complete();
    }

    listenSelf((_, next) {
      if (!waiting(next)) reach();
    });
    ref.onDispose(reach);
    return reached.future;
  }

  JobWatch _watcher() => JobWatch(
    timeout: patience,
    isAlive: () => ref.mounted,
    onSnapshot: (job) {
      if (ref.mounted) state = JobRunState(running: true, progress: job.progress, tag: state.tag);
    },
  );

  Future<void> _watch(Future<JobOutcome> Function() run, Object? tag) async {
    state = JobRunState(running: true, tag: tag);
    try {
      final outcome = await run();
      if (!ref.mounted) return;
      switch (outcome) {
        case JobAbandoned():
          return;
        case JobTimedOut():
          state = const JobRunState(
            error: 'The run is still going on the server. Come back in a while and it will be here.',
          );
          return;
        case JobFinished(:final job):
          // Before the state: a page listening for the run to settle reads
          // what onFinished kept the moment the state changes.
          if (job?.status == JobStatus.done) onFinished(job?.result);
          state = switch (job?.status) {
            JobStatus.error => JobRunState(error: job?.errorDetail ?? "The run didn't finish. Run it again."),
            JobStatus.cancelled => const JobRunState(error: 'The run was cancelled.'),
            _ => const JobRunState(),
          };
      }
      onLanded();
    } catch (e) {
      if (!ref.mounted) return;
      state = reportQuotaRefusal(e)
          ? const JobRunState()
          : JobRunState(
              error: messageFor(e),
              denial: e is ServerError && e.code == 'plan_insufficient' ? e.denial ?? const PlanDenial() : null,
            );
    }
  }

  void dismissError() {
    if (!state.running) state = const JobRunState();
  }
}
