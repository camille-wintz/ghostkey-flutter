import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../server/dto/projects.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/folder_picker_sheet.dart';
import '../../../ui/menu_sheet.dart';
import '../../../ui/name_sheet.dart';

// The small sheets a held row can open: its menu, the rename, where to move
// it, and the delete confirmation. Sheets rather than dialogs — the list stays visible
// behind them, which is where the row came from.

enum RowAction { rename, move, versions, delete }

/// What can be done to a row: rename it, delete it, move a chapter to a
/// folder, and — for the chapter that is open — go back to an earlier version.
Future<RowAction?> showRowMenu(
  BuildContext context, {
  required String label,
  bool movable = false,
  bool versions = false,
}) => showMenuSheet<RowAction>(
  context,
  title: label,
  entries: [
    const MenuEntry(icon: LucideIcons.pencil, label: 'Rename', value: RowAction.rename),
    if (movable) const MenuEntry(icon: LucideIcons.folderInput, label: 'Move to', value: RowAction.move),
    if (versions) const MenuEntry(icon: LucideIcons.history, label: 'Earlier versions', value: RowAction.versions),
    const MenuEntry(icon: LucideIcons.trash2, label: 'Delete', value: RowAction.delete, destructive: true),
  ],
);

/// A new title for the row, or null — also when it is unchanged.
Future<String?> showRenameSheet(BuildContext context, {required String current}) async {
  final next = await showNameSheet(context, eyebrow: 'Rename', current: current, action: 'Rename');
  return next == null || next == current.trim() ? null : next;
}

/// Where a chapter goes: a folder, outside them all, or a new one.
Future<FolderPick?> showMoveSheet(
  BuildContext context, {
  required List<ChapterGroup> folders,
  required String? current,
}) => showFolderPickerSheet(
  context,
  eyebrow: 'Move to',
  outsideLabel: 'Not in a folder',
  outsideIcon: LucideIcons.bookOpen,
  folders: [for (final folder in folders) (id: folder.id, name: folder.name)],
  current: current,
  createLabel: 'New folder',
);

/// A new folder's name, or null.
Future<String?> showNewFolderSheet(BuildContext context) =>
    showNameSheet(context, eyebrow: 'New folder', current: '', action: 'Create', placeholder: 'Folder name');

/// Whether to go through with a delete. A chapter waits in Deleted chapters;
/// a note has nowhere to come back from.
Future<bool> confirmDelete(BuildContext context, {required String label, required bool isNote}) => showConfirmSheet(
  context,
  eyebrow: 'Delete',
  title: 'Delete "$label"?',
  message: isNote ? 'Its text goes with it.' : 'You can bring it back from Deleted chapters, under History on the Streaks page.',
  confirmLabel: 'Delete',
  cancelLabel: 'Keep',
  destructive: true,
);

/// Whether to go through with a folder's delete. Only the folder goes.
Future<bool> confirmDeleteFolder(BuildContext context, {required String name}) => showConfirmSheet(
  context,
  eyebrow: 'Delete folder',
  title: 'Delete "$name"?',
  message: 'Its chapters stay in the book, where the folder was.',
  confirmLabel: 'Delete',
  cancelLabel: 'Keep',
  destructive: true,
);
