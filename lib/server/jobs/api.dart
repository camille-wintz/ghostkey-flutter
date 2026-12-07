import '../client.dart';
import '../dto/jobs.dart';
import '../dto/json.dart';

/// GET /api/projects/{id}/jobs/{jobId} — one job's current state. Mobile
/// follows a job by asking, where the desktop is told over `/ws`.
Future<JobSnapshot> getJob(String projectId, String jobId) async {
  final res = await apiFetch('/api/projects/$projectId/jobs/$jobId');
  return JobSnapshot.fromJson(asJson(res.jsonObject()['job']));
}

/// POST /api/projects/{id}/jobs — start a pipeline and get its first
/// snapshot. 409 `job_running` when a job of the same kind is already going.
Future<JobSnapshot> startJob(String projectId, String kind, {Map<String, dynamic> params = const {}}) async {
  final res = await apiFetch('/api/projects/$projectId/jobs', method: 'POST', body: {'kind': kind, ...params});
  return JobSnapshot.fromJson(asJson(res.jsonObject()['job']));
}

/// GET /api/projects/{id}/jobs — running rows plus retained finished ones,
/// newest first.
Future<List<JobSnapshot>> listJobs(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/jobs');
  return asJsonList(res.jsonObject()['jobs']).map(JobSnapshot.fromJson).toList();
}

/// DELETE /api/projects/{id}/jobs/{jobId} — cancel a running job, or dismiss
/// a finished one (its row, and whatever result it held, is deleted). Closing
/// a card holding continuity questions (a finished continuity row, or the
/// synthetic `cq-<projectId>`) sticks: the feed stops carrying them until the
/// next run, and they stay answerable from the report.
Future<void> dismissJob(String projectId, String jobId) async {
  await apiFetch('/api/projects/$projectId/jobs/$jobId', method: 'DELETE');
}

/// POST /api/projects/{id}/jobs/{jobId}/answer — the author's answer to a
/// job's question. `jobId` may be the synthetic `cq-<projectId>` the list
/// carries for continuity questions that outlived their run (until that card
/// is closed — then the report's `answerContinuityQuestion` is the door).
Future<void> answerJobQuestion(
  String projectId,
  String jobId, {
  required String questionId,
  required String optionId,
  String? text,
}) async {
  await apiFetch(
    '/api/projects/$projectId/jobs/$jobId/answer',
    method: 'POST',
    body: {'question_id': questionId, 'option_id': optionId, if (text != null && text.isNotEmpty) 'text': text},
  );
}

/// GET /api/projects/{id}/jobs/estimate — the credits a start of [kind] is
/// expected to spend, for any kind priced by what it spends. Null for a kind
/// with no estimate.
/// `params` are the start's, as the server would parse its body — a kind that
/// needs one to price a run refuses the estimate without it.
Future<int?> getJobEstimate(String projectId, String kind, [Map<String, String> params = const {}]) async {
  final query = Uri(queryParameters: {'kind': kind, ...params}).query;
  final res = await apiFetch('/api/projects/$projectId/jobs/estimate?$query');
  final credits = res.jsonObject()['credits'];
  return credits is num ? credits.round() : null;
}
