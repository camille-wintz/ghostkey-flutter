import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/map_places.dart';
import '../../ectoplasm/maps.dart';
import '../../server/dto/maps.dart';
import '../../ui/press.dart';
import '../../veil/providers.dart' show seriesAssetUrl;
import 'map_controls.dart';
import 'map_panel.dart';

/// A place tapped on a map: what it is, the map drawn of it when there is
/// one, and the changes most asked of a place, each a sentence started in the
/// map's conversation for the author to finish.
class PlacePanel extends ConsumerWidget {
  const PlacePanel({
    super.key,
    required this.mapKey,
    required this.place,
    required this.onAsk,
    required this.onOpenMap,
    required this.onClose,
  });
  final MapKey mapKey;
  final MapPlace place;
  final ValueChanged<String> onAsk;
  final ValueChanged<MapSummary> onOpenMap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = placeNameCase(place.name);
    final own = mapOf(ref.watch(mapsProvider(mapKey.projectId)).value ?? const [], place.name, except: mapKey.mapId);
    return MapPanel(
      gap: 14,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kindWord(place.kind), style: DsStyle.ui(const DsStep(14, 20), color: Ds.mid)),
                  Semantics(header: true, child: Text(name, style: DsStyle.prose(const DsStep(32, 38)))),
                ],
              ),
            ),
            MapIconButton(icon: LucideIcons.x, label: 'Close', onPressed: onClose),
          ],
        ),
        if (own != null) _OwnMap(projectId: mapKey.projectId, map: own, kind: place.kind, onOpen: () => onOpenMap(own)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MapChip(label: 'Rename', onPressed: () => onAsk(MapAsks.rename(name))),
            MapChip(label: 'Move it', onPressed: () => onAsk(MapAsks.move(name))),
            MapChip(label: 'Change what it is', onPressed: () => onAsk(MapAsks.recast(name))),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: MapTextButton(
            label: 'Take it off the map',
            color: Ds.attention300,
            onPressed: () => onAsk(MapAsks.remove(name)),
          ),
        ),
      ],
    );
  }
}

class _OwnMap extends ConsumerWidget {
  const _OwnMap({required this.projectId, required this.map, required this.kind, required this.onOpen});
  final String projectId;
  final MapSummary map;
  final String kind;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(mapProvider((projectId: projectId, mapId: map.id))).value;
    final url = seriesAssetUrl(detail?.picture?.seriesId, detail?.picture?.assetId);
    final places = detail?.drawing.places.length;
    final what = switch (kind) {
      'capital' || 'city' => 'city',
      'town' || 'village' || 'fort' || 'port' => kind,
      _ => null,
    };
    return Press(
      onPressed: onOpen,
      builder: (context, pressed) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: pressed ? Ds.raise : Ds.veilHi,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            if (url != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(url, width: 104, height: 68, fit: BoxFit.cover, excludeFromSemantics: true),
              ),
              const SizedBox(width: 14),
            ] else
              const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    what == null ? 'Open its map' : 'Open the $what map',
                    style: DsStyle.ui(const DsStep(16, 24), color: Ds.hi, weight: FontWeight.w600),
                  ),
                  if (places != null)
                    Text(
                      places == 1 ? '1 place' : '$places places',
                      style: DsStyle.ui(const DsStep(14, 20), color: Ds.mid),
                    ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 20, color: Ds.mid),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
