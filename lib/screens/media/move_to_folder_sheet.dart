import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../server/dto/media.dart';
import '../../ui/folder_picker_sheet.dart';

/// Where to move a picture: Unfiled, or one of the folders, the one it is
/// in ticked. Resolves with the destination — `folderId` null for Unfiled —
/// or null when closed or when the picture's own place is picked.
Future<({String? folderId})?> showMoveToFolderSheet(
  BuildContext context, {
  required List<MediaFolder> folders,
  required String? current,
}) async {
  final picked = await showFolderPickerSheet(
    context,
    eyebrow: 'Move to folder',
    outsideLabel: 'Unfiled',
    outsideIcon: LucideIcons.inbox,
    folders: [for (final folder in folders) (id: folder.id, name: folder.name)],
    current: current,
  );
  return picked == null ? null : (folderId: picked.folderId);
}
