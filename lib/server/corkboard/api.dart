import '../client.dart';
import '../dto/corkboard.dart';
import '../dto/json.dart';

String _boards(String projectId) => '/api/projects/$projectId/seance/boards';
String _research(String projectId) => '/api/projects/$projectId/research';

/// GET — the series' boards, without their blocks.
Future<List<BoardSummary>> listBoards(String projectId) async {
  final res = await apiFetch(_boards(projectId));
  return asJsonList(res.jsonObject()['boards']).map(BoardSummary.fromJson).toList();
}

Future<Board> getBoard(String projectId, String boardId) async {
  final res = await apiFetch('${_boards(projectId)}/${Uri.encodeComponent(boardId)}');
  return Board.fromJson(asJson(res.jsonObject()['board']));
}

/// POST — 409 when the series already has a board by that name.
Future<Board> createBoard(String projectId, String name) async {
  final res = await apiFetch(_boards(projectId), method: 'POST', body: {'name': name});
  return Board.fromJson(asJson(res.jsonObject()['board']));
}

/// PATCH — the autosave: any of the blocks and the name.
Future<void> patchBoard(String projectId, String boardId, {List<BoardBlock>? blocks, String? name}) async {
  await apiFetch(
    '${_boards(projectId)}/${Uri.encodeComponent(boardId)}',
    method: 'PATCH',
    body: {'blocks': ?blocks?.map((b) => b.toJson()).toList(), 'name': ?name},
  );
}

Future<void> deleteBoard(String projectId, String boardId) async {
  await apiFetch('${_boards(projectId)}/${Uri.encodeComponent(boardId)}', method: 'DELETE');
}

/// GET — the series' research runs, newest first.
Future<List<ResearchRun>> listResearch(String projectId) async {
  final res = await apiFetch(_research(projectId));
  return asJsonList(res.jsonObject()['runs']).map(ResearchRun.fromJson).toList();
}

Future<ResearchRun> getResearch(String projectId, String runId) async {
  final res = await apiFetch('${_research(projectId)}/${Uri.encodeComponent(runId)}');
  return ResearchRun.fromJson(asJson(res.jsonObject()['run']));
}

/// PATCH — the author's keep or drop on sources, by source id.
Future<ResearchRun> patchResearchKept(String projectId, String runId, Map<String, bool> kept) async {
  final res = await apiFetch(
    '${_research(projectId)}/${Uri.encodeComponent(runId)}',
    method: 'PATCH',
    body: {'kept': kept},
  );
  return ResearchRun.fromJson(asJson(res.jsonObject()['run']));
}
