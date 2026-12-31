import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../scenes/providers.dart';
import '../../server/dto/scenes.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import 'scene_row.dart';

/// What was picked in the scenes sheet.
sealed class ScenePick {
  const ScenePick();
}

class WholeChapter extends ScenePick {
  const WholeChapter();
}

class OneScene extends ScenePick {
  const OneScene(this.id);
  final String id;
}

/// The open chapter's scenes: the chapter whole, then each part of it that can
/// be opened on its own. A sheet over the page rather than rows in the chapter
/// list, whose rows are the book's order and drag as such. Null when it is
/// closed with nothing picked.
Future<ScenePick?> showScenesSheet(
  BuildContext context, {
  required String chapter,
  required ChapterScenesKey scenes,
  required String? current,
}) => showGkSheet<ScenePick>(
  context,
  header: SheetHeader(eyebrow: chapter, onClose: () => Navigator.of(context).pop()),
  builder: (sheet) => Consumer(
    builder: (context, ref, _) {
      void pick(ScenePick pick) => Navigator.of(sheet).pop(pick);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneRow(label: 'The whole chapter', open: current == null, onPressed: () => pick(const WholeChapter())),
            const Padding(padding: EdgeInsets.fromLTRB(12, 16, 12, 6), child: Eyebrow('Scenes')),
            for (final scene in ref.watch(chapterScenesProvider(scenes)).value ?? const <Scene>[])
              SceneRow(label: scene.label, open: scene.id == current, onPressed: () => pick(OneScene(scene.id))),
          ],
        ),
      );
    },
  ),
);
