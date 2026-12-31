import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../recovery/open_chapter.dart';
import '../../../recovery/providers.dart';
import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../../../store/active_project.dart';
import '../document_resolve.dart';
import '../recovery/chapter_versions_screen.dart';
import '../room_alert.dart';
import 'chapter_nav_state.dart';
import 'row_sheets.dart';
import 'tree_edits.dart';

/// A document's menu — rename it, move a chapter to a folder, read its earlier
/// versions, delete it — and what follows each.
///
/// One owner for both doors to it: a held row in the chapter list, and the
/// corner of the open chapter's title block. Renaming the chapter you are in
/// moves the active filename with it; deleting it empties the selection, which
/// is what brings the list back up.
///
/// [open] is the editor holding the document, from the chapter's own door.
/// Only there are its versions offered: a restore goes through the editor.
Future<void> showDocumentMenu(
  BuildContext context,
  WidgetRef ref, {
  required ChapterNavState state,
  required RecentRename recent,
  required ProjectFull data,
  required DocumentSummary doc,
  OpenChapter? open,
}) async {
  final isNote = data.notes.any((n) => n.id == doc.id);
  // The server keeps no versions of a note: there is only something to go back
  // to when words of it were set aside on this phone.
  final versions =
      open != null &&
      (!isNote || (await ref.read(draftJournalProvider).listAside(data.project.id, doc.id)).isNotEmpty);
  if (!context.mounted) return;
  final action = await showRowMenu(
    context,
    label: doc.label,
    movable: !isNote,
    versions: versions,
  );
  if (!context.mounted || action == null) return;

  final active = ref.read(activeProjectProvider).activeChapter;
  switch (action) {
    case RowAction.rename:
      final title = await showRenameSheet(context, current: doc.label);
      if (!context.mounted || title == null) return;
      await _guard(context, () async {
        final filename = await state.rename(doc, title);
        if (doc.filename == active) {
          recent.note(doc.id, filename);
          ref.read(activeProjectProvider.notifier).setActiveChapter(filename);
        }
      }, 'Rename failed');
    case RowAction.move:
      final tree = state.chaptersOf(data);
      final to = await showMoveSheet(
        context,
        folders: tree.whereType<ChapterGroup>().toList(),
        current: folderIdOf(tree, doc.id),
      );
      if (!context.mounted || to == null) return;
      final name = to.create ? await showNewFolderSheet(context) : null;
      if (!context.mounted || (to.create && name == null)) return;
      await _guard(
        context,
        () => name == null ? state.moveToFolder(data, doc, to.folderId) : state.moveToNewFolder(data, doc, name),
        'Could not move chapter',
      );
    case RowAction.versions:
      if (open == null) return;
      await openChapterVersions(
        context,
        projectId: data.project.id,
        documentId: doc.id,
        kind: isNote ? DocumentKind.note : DocumentKind.chapter,
        title: doc.label,
        open: open,
      );
    case RowAction.delete:
      if (!await confirmDelete(context, label: doc.label, isNote: isNote) || !context.mounted) return;
      await _guard(context, () async {
        // The last words typed go into the deleted copy, or restoring it would
        // bring the chapter back without them.
        await open?.settle();
        await (isNote ? state.deleteNote(data, doc) : state.deleteChapter(data, doc));
        if (doc.filename == active) ref.read(activeProjectProvider.notifier).setActiveChapter(null);
      }, 'Could not delete');
  }
}

/// A folder's menu: rename it, or delete it and leave its chapters.
Future<void> showFolderMenu(
  BuildContext context, {
  required ChapterNavState state,
  required ProjectFull data,
  required String folderId,
  required String name,
}) async {
  final action = await showRowMenu(context, label: name);
  if (!context.mounted || action == null) return;
  switch (action) {
    case RowAction.rename:
      final next = await showRenameSheet(context, current: name);
      if (!context.mounted || next == null) return;
      await _guard(context, () => state.renameFolder(data, folderId, next), 'Rename failed');
    case RowAction.delete:
      if (!await confirmDeleteFolder(context, name: name) || !context.mounted) return;
      await _guard(context, () => state.deleteFolder(data, folderId), 'Could not delete folder');
    case RowAction.move || RowAction.versions:
      return;
  }
}

Future<void> _guard(BuildContext context, Future<void> Function() write, String title) async {
  try {
    await write();
  } catch (e) {
    if (context.mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
  }
}
