import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../media/library.dart';
import '../server/corkboard/api.dart';
import '../server/dto/corkboard.dart';
import '../server/jobs/api.dart';
import '../server/jobs/job_run.dart';
import '../server/providers.dart';

/// The series' boards, newest change first.
final boardsProvider = FutureProvider.autoDispose.family<List<BoardSummary>, String>((ref, projectId) async {
  final boards = await listBoards(projectId);
  return boards..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
});

final boardProvider = FutureProvider.autoDispose.family<Board, ({String projectId, String boardId})>(
  (ref, key) => getBoard(key.projectId, key.boardId),
);

/// The series' research runs, newest first.
final researchRunsProvider = FutureProvider.autoDispose.family<List<ResearchRun>, String>(
  (ref, projectId) => listResearch(projectId),
);

final researchRunProvider = FutureProvider.autoDispose.family<ResearchRun, ({String projectId, String runId})>(
  (ref, key) => getResearch(key.projectId, key.runId),
);

/// "Research it": the `research_sources` job finds and checks sources for a
/// question and makes a run. [landedOn] is that run once it has finished.
class ResearchSourcesRun extends JobRun {
  ResearchSourcesRun(String projectId) : super((projectId: projectId, kind: 'research_sources', subject: null));

  String? landedOn;

  @override
  Duration get patience => const Duration(minutes: 10);

  /// [urls] are the author's own links, read and checked like the rest.
  Future<void> research(String prompt, {List<String> urls = const []}) =>
      start({'prompt': prompt, if (urls.isNotEmpty) 'urls': urls});

  @override
  void onFinished(Object? result) {
    final runId = result is Map ? result['run_id'] : null;
    landedOn = runId is String ? runId : null;
  }

  @override
  void onLanded() {
    ref.invalidate(researchRunsProvider(key.projectId));
    ref.invalidate(quotaProvider);
  }
}

final researchSourcesRunProvider = NotifierProvider.autoDispose.family<ResearchSourcesRun, JobRunState, String>(
  ResearchSourcesRun.new,
);

/// "Draw the board": the `research_board` job hangs a board from a run's
/// kept sources. [landedOn] is the board once it is drawn.
class ResearchBoardRun extends JobRun {
  ResearchBoardRun(({String projectId, String runId}) k)
    : super((projectId: k.projectId, kind: 'research_board', subject: k.runId));

  String? landedOn;

  @override
  Duration get patience => const Duration(minutes: 10);

  Future<void> draw() => start({'run_id': key.subject});

  @override
  void onFinished(Object? result) {
    final boardId = result is Map ? result['board_id'] : null;
    landedOn = boardId is String ? boardId : null;
  }

  @override
  void onLanded() {
    ref.invalidate(boardsProvider(key.projectId));
    // The pictures it pinned were added to the library as it drew.
    ref.invalidate(libraryProvider(key.projectId));
    ref.invalidate(researchRunsProvider(key.projectId));
    ref.invalidate(researchRunProvider((projectId: key.projectId, runId: key.subject!)));
    ref.invalidate(quotaProvider);
  }
}

final researchBoardRunProvider = NotifierProvider.autoDispose
    .family<ResearchBoardRun, JobRunState, ({String projectId, String runId})>(ResearchBoardRun.new);

/// What a start of a job kind is expected to spend, in credits. `params` is
/// the start's body as a query string (`prompt=estimate`), so the key holds by
/// value.
final jobEstimateProvider = FutureProvider.autoDispose.family<int?, ({String projectId, String kind, String params})>(
  (ref, key) => getJobEstimate(key.projectId, key.kind, Uri.splitQueryString(key.params)),
);
