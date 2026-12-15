import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../veil/maps.dart';
import '../../veil/providers.dart';

/// The map the author was last in, as the list's one big thing: its picture,
/// its name, and what it holds.
class MapLeadCard extends ConsumerWidget {
  const MapLeadCard({super.key, required this.projectId, required this.summary, required this.onOpen});
  final String projectId;
  final MapSummary summary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(mapProvider((projectId: projectId, mapId: summary.id))).value;
    final url = seriesAssetUrl(map?.picture?.seriesId, map?.picture?.assetId);
    final line = map == null ? null : _line(map);
    return LitSurface(
      onPressed: onOpen,
      semanticLabel: 'Open ${summary.name}',
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (url != null)
            AspectRatio(
              aspectRatio: 16 / 7,
              child: Image.network(url, fit: BoxFit.cover),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Where you left off', color: Ds.accent300),
                const SizedBox(height: 2),
                Text(summary.name, style: DsStyle.prose(DsText.title)),
                if (line != null) ...[
                  const SizedBox(height: 4),
                  Text(line, style: DsStyle.ui(const DsStep(14, 20), color: Ds.soft)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _line(MapDetail map) {
    final places = map.drawing.places.length;
    final trips = map.trips.length;
    if (!map.drawn) return 'Still being talked through on the desktop';
    if (map.picture == null) return 'No picture yet: draw it again on the desktop';
    return [
      places == 1 ? '1 place' : '$places places',
      if (trips > 0) trips == 1 ? '1 trip' : '$trips trips',
    ].join(' · ');
  }
}
