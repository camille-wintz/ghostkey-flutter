import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/scenes.dart';
import '../server/scenes/api.dart';
import '../server/ws.dart';

typedef ChapterScenesKey = ({String projectId, String documentId});

/// One chapter's scenes in order; empty when it has none. Read again when the
/// server says they changed: its run cut or named them, an edit removed one.
/// It does not say when ranges move with the typing, so whoever slices by them
/// asks again first (scene_view.dart).
final chapterScenesProvider = FutureProvider.autoDispose.family<List<Scene>, ChapterScenesKey>((ref, key) async {
  final feed = ref.watch(realtimeProvider);
  final changes = feed.project(key.projectId).listen((e) {
    if (e.entity == 'scenes' && e.id == key.documentId) ref.invalidateSelf();
  });
  final resyncs = feed.resyncs.listen((_) => ref.invalidateSelf());
  ref.onDispose(() {
    unawaited(changes.cancel());
    unawaited(resyncs.cancel());
  });
  final scenes = await listScenes(key.projectId);
  return scenes.where((s) => s.documentId == key.documentId).toList()..sort((a, b) => a.position - b.position);
});

/// The boundary write, so a test can answer for the server.
final moveSceneStartProvider = Provider<MoveSceneStart>((ref) => moveSceneStart);

typedef MoveSceneStart = Future<void> Function(
  String projectId,
  String sceneId, {
  required int start,
  required int documentVersion,
});
