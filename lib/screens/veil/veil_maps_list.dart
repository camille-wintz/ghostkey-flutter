import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/dates.dart';
import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../ui/page_row.dart';
import '../../ui/state_screen.dart';
import '../../veil/maps.dart';
import 'map_lead_card.dart';
import 'map_screen.dart';

/// Veil's Maps tab: the map last changed as a big card, the others under it.
/// Each opens on its picture, with who is where and its trips. Maps are drawn
/// on the desktop.
class VeilMapsList extends ConsumerWidget {
  const VeilMapsList({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = ref.watch(mapsProvider(projectId));
    void open(MapSummary map) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MapScreen(projectId: projectId, summary: map),
      ),
    );
    return switch (maps) {
      AsyncData(:final value) when value.isEmpty => const StateScreen(
        icon: LucideIcons.map,
        message: 'No maps yet.',
        detail: 'Draw one in Veil on the desktop, from your book or a sketch, and it opens here.',
      ),
      AsyncData(:final value) => _list(context, newestFirst(value), open),
      AsyncError(:final error) => StateScreen(
        message: 'Could not load the maps.',
        detail: messageFor(error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(mapsProvider(projectId)),
      ),
      _ => const StateScreen(spinner: true, message: 'Looking for maps…'),
    };
  }

  Widget _list(BuildContext context, List<MapSummary> maps, void Function(MapSummary) open) => ListView(
    padding: EdgeInsets.fromLTRB(16, 16, 16, 40 + MediaQuery.paddingOf(context).bottom),
    children: [
      MapLeadCard(projectId: projectId, summary: maps.first, onOpen: () => open(maps.first)),
      const SizedBox(height: 14),
      for (final map in maps.skip(1))
        PageRow(
          icon: LucideIcons.map,
          label: map.name,
          description: 'Changed ${relativeTime(map.updatedAt)}',
          onOpen: () => open(map),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 8, 0),
        child: Text(
          'New maps are drawn on the desktop, from your book or a photo of your sketch.',
          textAlign: TextAlign.center,
          style: DsStyle.ui(DsText.ui, color: Ds.low),
        ),
      ),
    ],
  );
}

/// The map changed last first: the one the author was in.
List<MapSummary> newestFirst(List<MapSummary> maps) => [...maps]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
