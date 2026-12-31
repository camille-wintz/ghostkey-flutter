import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../server/dto/projects.dart';
import '../../../server/errors.dart';
import '../room_alert.dart';
import 'chapter_nav_state.dart';
import 'row_sheets.dart';

// Adding to the book, from the dock's plus or from the list itself: the write,
// what follows it, and the refusal said.

/// A blank chapter, last in the book or in [inFolder], opened.
Future<void> addChapter(
  BuildContext context, {
  required ChapterNavState state,
  required ProjectFull data,
  required ValueChanged<String> onOpen,
  String? inFolder,
}) => _guard(context, () async {
  final filename = await state.createChapter(data, inFolder: inFolder);
  if (context.mounted) onOpen(filename);
}, 'Could not create chapter');

/// A blank note, last of the book's, opened.
Future<void> addNote(
  BuildContext context, {
  required ChapterNavState state,
  required ProjectFull data,
  required ValueChanged<String> onOpen,
}) => _guard(context, () async {
  final filename = await state.createNote(data);
  if (context.mounted) onOpen(filename);
}, 'Could not create note');

/// A folder, once it has a name. [onNamed] is before the write: the list that
/// will show it comes up then, and scrolls to it by itself.
Future<void> addFolder(
  BuildContext context, {
  required ChapterNavState state,
  required ProjectFull data,
  required VoidCallback onNamed,
}) async {
  final name = await showNewFolderSheet(context);
  if (name == null || !context.mounted) return;
  onNamed();
  await _guard(context, () => state.createFolder(data, name), 'Could not create folder');
}

Future<void> _guard(BuildContext context, Future<void> Function() write, String title) async {
  try {
    await write();
  } catch (e) {
    if (context.mounted) unawaited(showRoomAlert(context, title: title, message: messageFor(e)));
  }
}
