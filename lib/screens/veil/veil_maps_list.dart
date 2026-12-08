import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../server/errors.dart';
import '../../ui/page_row.dart';
import '../../ui/state_screen.dart';
import '../../veil/maps.dart';
import 'map_screen.dart';

/// Veil's Maps tab: the series' drawn maps, each opening on its picture.
class VeilMapsList extends ConsumerWidget {
  const VeilMapsList({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = ref.watch(mapsProvider(projectId));
    return switch (maps) {
      AsyncData(:final value) when value.isEmpty => const StateScreen(
        icon: LucideIcons.map,
        message: 'No maps yet.',
        detail: 'Maps are drawn in Veil on the desktop, and open here to read.',
      ),
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 40),
        children: [
          for (final map in value)
            PageRow(
              icon: LucideIcons.map,
              label: map.name,
              description: 'Open the map',
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MapScreen(projectId: projectId, summary: map),
                ),
              ),
            ),
        ],
      ),
      AsyncError(:final error) => StateScreen(
        message: 'Could not load the maps.',
        detail: messageFor(error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(mapsProvider(projectId)),
      ),
      _ => const StateScreen(spinner: true, message: 'Looking for maps…'),
    };
  }
}
