import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../server/projects/api.dart';
import '../../server/providers.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/menu_sheet.dart';
import '../../ui/notice_modal.dart';

enum _ProjectAction { delete }

/// A book on the shelf with its menu: [builder] draws it and is handed what
/// opens the menu. While a delete is on its way the book dims and refuses
/// presses, until the shelf comes back without it. Key it by the project, or
/// the next book inherits the dimming.
class WithProjectMenu extends StatefulWidget {
  const WithProjectMenu({super.key, required this.project, required this.builder});
  final ProjectMeta project;
  final Widget Function(BuildContext context, VoidCallback openMenu) builder;

  @override
  State<WithProjectMenu> createState() => _WithProjectMenuState();
}

class _WithProjectMenuState extends State<WithProjectMenu> {
  bool _deleting = false;

  Future<void> _open() async {
    await _showProjectMenu(context, widget.project, onDeleting: () => _setDeleting(true));
    _setDeleting(false);
  }

  void _setDeleting(bool value) {
    if (mounted && _deleting != value) setState(() => _deleting = value);
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: _deleting,
    child: Opacity(opacity: _deleting ? 0.45 : 1, child: widget.builder(context, _open)),
  );
}

/// Delete the book, asked once. Returns once the shelf has been re-read.
Future<void> _showProjectMenu(BuildContext context, ProjectMeta project, {required VoidCallback onDeleting}) async {
  // The container, not a widget's ref: the card this came from can be gone
  // (an open folder closed, the shelf re-read) before the server answers.
  final container = ProviderScope.containerOf(context, listen: false);
  final title = project.displayTitle;
  final action = await showMenuSheet<_ProjectAction>(
    context,
    title: title,
    entries: const [
      MenuEntry(icon: LucideIcons.trash2, label: 'Delete project', value: _ProjectAction.delete, destructive: true),
    ],
  );
  if (action == null || !context.mounted) return;
  final ok = await showConfirmSheet(
    context,
    eyebrow: 'Delete project',
    title: 'Delete $title?',
    message: 'Its chapters, notes and chats go with it, and this can\'t be undone. A world bible it shares with other books stays.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (!ok) return;
  onDeleting();
  try {
    await deleteProject(project.id);
  } catch (e) {
    if (context.mounted) {
      unawaited(
        showNoticeModal(
          context,
          eyebrow: 'Delete project',
          title: '$title is still on your shelf',
          action: 'Got it',
          children: [NoticeText(messageFor(e))],
        ),
      );
    }
    return;
  }
  container.invalidate(projectsProvider);
  container.invalidate(seriesByIdProvider);
  try {
    await container.read(projectsProvider(project.folderId).future);
  } catch (_) {
    // The shelf says so itself.
  }
}
