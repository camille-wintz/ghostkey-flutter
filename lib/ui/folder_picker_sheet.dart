import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'menu_sheet.dart';
import 'sheet.dart';

/// Where a thing was sent: a folder by id, no folder (`folderId` null), or a
/// folder still to be made ([create]).
typedef FolderPick = ({String? folderId, bool create});

/// Which folder to move a thing to: outside them all, one of them, or — with
/// [createLabel] — a new one. The place it is in is ticked. Resolves with
/// null when closed or when the thing's own place is picked.
Future<FolderPick?> showFolderPickerSheet(
  BuildContext context, {
  required String eyebrow,
  required String outsideLabel,
  required IconData outsideIcon,
  required List<({String id, String name})> folders,
  required String? current,
  String? createLabel,
}) async {
  final picked = await showGkSheet<FolderPick>(
    context,
    header: SheetHeader(eyebrow: eyebrow, onClose: () => Navigator.of(context).pop()),
    builder: (sheet) => SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MenuRow(
            icon: current == null ? LucideIcons.check : outsideIcon,
            label: outsideLabel,
            onPressed: () => Navigator.of(sheet).pop((folderId: null, create: false)),
          ),
          for (final folder in folders)
            MenuRow(
              icon: current == folder.id ? LucideIcons.check : LucideIcons.folder,
              label: folder.name,
              onPressed: () => Navigator.of(sheet).pop((folderId: folder.id, create: false)),
            ),
          if (createLabel != null)
            MenuRow(
              icon: LucideIcons.folderPlus,
              label: createLabel,
              onPressed: () => Navigator.of(sheet).pop((folderId: null, create: true)),
            ),
        ],
      ),
    ),
  );
  if (picked == null || (!picked.create && picked.folderId == current)) return null;
  return picked;
}
