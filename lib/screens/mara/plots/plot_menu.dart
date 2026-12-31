import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../mara/plot_writes.dart';
import '../../../server/dto/plots.dart';
import '../../../server/errors.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/menu_sheet.dart';
import '../../../ui/name_sheet.dart';
import '../../../ui/notice_modal.dart';
import '../../project/project_root.dart';

enum _PlotAction { rename, delete }

/// A held plot's menu: rename it, or delete it once that is confirmed.
Future<void> showPlotMenu(BuildContext context, WidgetRef ref, Plot plot) async {
  final writes = ref.read(plotWritesProvider(ProjectScope.of(context)));
  final action = await showMenuSheet<_PlotAction>(
    context,
    title: plot.title,
    entries: const [
      MenuEntry(icon: LucideIcons.pencil, label: 'Rename', value: _PlotAction.rename),
      MenuEntry(icon: LucideIcons.trash2, label: 'Delete', value: _PlotAction.delete, destructive: true),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _PlotAction.rename:
      final name = await showNameSheet(
        context,
        eyebrow: 'Rename',
        current: plot.name ?? '',
        action: 'Rename',
        placeholder: 'What you want to call it',
        maxLength: 120,
      );
      if (name == null || name == plot.name) return;
      try {
        await writes.rename(plot, name);
      } catch (e) {
        if (context.mounted) await _failed(context, "The plot wasn't renamed.", e);
      }
    case _PlotAction.delete:
      if (!await _confirmDelete(context, plot)) return;
      try {
        await writes.delete(plot);
      } catch (e) {
        if (context.mounted) await _failed(context, "The plot wasn't deleted.", e);
      }
  }
}

Future<bool> _confirmDelete(BuildContext context, Plot plot) => showConfirmSheet(
  context,
  eyebrow: 'Delete plot',
  title: plot.name == null ? 'Delete this plot?' : 'Delete “${plot.name}”?',
  message: switch (plot.mode) {
    PlotMode.outline => "The outline goes for good, and any chapters proposed from it. The book isn't changed.",
    PlotMode.cards =>
      "The board and its cards go for good, and any chapters proposed from them. The book isn't changed.",
    PlotMode.chat => 'The conversation moves to the Archive in PhantomMemory. Restoring it there brings the plot back.',
  },
  confirmLabel: 'Delete',
  cancelLabel: 'Keep',
  destructive: true,
);

Future<void> _failed(BuildContext context, String title, Object error) =>
    showNoticeModal(context, eyebrow: 'Mara', title: title, action: 'OK', children: [NoticeText(messageFor(error))]);
