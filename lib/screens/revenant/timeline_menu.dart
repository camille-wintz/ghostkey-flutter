import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../server/dto/timelines.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/menu_sheet.dart';
import '../../ui/name_sheet.dart';
import 'timeline_row.dart';

enum TimelineAction { rename, delete }

/// What a held timeline offers.
Future<TimelineAction?> showTimelineMenu(BuildContext context, Timeline timeline) => showMenuSheet<TimelineAction>(
  context,
  title: timeline.name.isEmpty ? 'Untitled timeline' : timeline.name,
  entries: const [
    MenuEntry(icon: LucideIcons.pencil, label: 'Rename', value: TimelineAction.rename),
    MenuEntry(icon: LucideIcons.trash2, label: 'Delete', value: TimelineAction.delete, destructive: true),
  ],
);

/// A new name for the timeline, or null — also when it is unchanged.
Future<String?> showRenameTimelineSheet(BuildContext context, Timeline timeline) async {
  final next = await showNameSheet(
    context,
    eyebrow: 'Rename',
    current: timeline.name,
    action: 'Rename',
    maxLength: 120,
  );
  return next == timeline.name ? null : next;
}

/// Whether to go through with the delete: there is no way back from it.
Future<bool> confirmDeleteTimeline(BuildContext context, Timeline timeline) => showConfirmSheet(
  context,
  eyebrow: 'Delete timeline',
  title: timeline.name.isEmpty ? 'Delete this timeline?' : 'Delete “${timeline.name}”?',
  message: switch (timeline.points.length) {
    0 => "The book isn't changed.",
    1 => "The timeline and its one event go. The book isn't changed.",
    final n => "The timeline and its ${eventCount(n)} go. The book isn't changed.",
  },
  confirmLabel: 'Delete',
  cancelLabel: 'Keep',
  destructive: true,
);
