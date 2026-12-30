import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../ds/tokens.dart';
import '../../ectoplasm/maps.dart';
import '../../server/dto/maps.dart';
import '../../ui/press.dart';
import '../../veil/providers.dart' show seriesAssetUrl;

/// The way into a map: its picture, its name on the dark at its foot. The one
/// the author was last in is [lead], and lit.
class MapDoor extends ConsumerWidget {
  const MapDoor({super.key, required this.projectId, required this.summary, required this.onOpen, this.lead = false});
  final String projectId;
  final MapSummary summary;
  final VoidCallback onOpen;
  final bool lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(mapProvider((projectId: projectId, mapId: summary.id))).value;
    final url = seriesAssetUrl(map?.picture?.seriesId, map?.picture?.assetId);
    return Press(
      onPressed: onOpen,
      semanticLabel: 'Open ${summary.name}',
      builder: (context, pressed) => AnimatedOpacity(
        duration: DsMotion.duration,
        opacity: pressed ? 0.85 : 1,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Ds.panel,
            borderRadius: BorderRadius.circular(DsGeom.radius),
            boxShadow: lead ? [BoxShadow(color: Ds.accentMix(28), blurRadius: 24)] : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url != null)
                Image.network(url, fit: BoxFit.cover, alignment: const Alignment(0, -0.4), excludeFromSemantics: true),
              Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 56, 16, 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: const [0.42, 1],
                      colors: [Ds.panel, Ds.panel.withValues(alpha: 0)],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DsStyle.prose(DsText.title),
                      ),
                      Text(_line(map), style: DsStyle.ui(const DsStep(14, 20), color: Ds.soft)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _line(MapDetail? map) {
    if (map != null && !map.drawn) return 'A few questions first: open it to answer';
    if (map != null && map.picture == null) return 'No picture yet: open it and ask for one';
    if (!lead) return 'Changed ${relativeTime(summary.updatedAt)}';
    if (map == null) return 'Where you left off';
    final places = map.drawing.places.length;
    return 'Where you left off, ${places == 1 ? '1 place' : '$places places'}';
  }
}
