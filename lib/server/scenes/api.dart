import '../client.dart';
import '../dto/json.dart';
import '../dto/scenes.dart';

/// GET /api/projects/{id}/scenes — every scene of the draft being written in,
/// by chapter then place. Empty for a chapter the server has not cut yet.
Future<List<Scene>> listScenes(String projectId) async {
  final res = await apiFetch('/api/projects/$projectId/scenes');
  return asJsonList(res.jsonObject()['scenes']).map(Scene.fromJson).toList();
}

/// PATCH /api/projects/{id}/scenes/{sid} — says where a scene starts in the
/// chapter as saved at [documentVersion]. Moves no text: what lies between the
/// old start and the new one changes hands with the scene before.
Future<void> moveSceneStart(String projectId, String sceneId, {required int start, required int documentVersion}) =>
    apiFetch(
      '/api/projects/$projectId/scenes/$sceneId',
      method: 'PATCH',
      body: {'start': start, 'document_version': documentVersion},
    );
