import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../veil/map_lettering.dart';
import '../../veil/maps.dart';
import '../../veil/providers.dart';
import 'map_names_painter.dart';

/// One drawn map, to read: its picture with the names lettered over it,
/// pinched to zoom. Drawing it, its scale and its trips stay on the desk.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key, required this.projectId, required this.summary});
  final String projectId;
  final MapSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (projectId: projectId, mapId: summary.id);
    final map = ref.watch(mapProvider(key));
    final Widget body = switch (map) {
      AsyncData(:final value) => _body(value),
      AsyncError(:final error) => StateScreen(
        message: 'Could not open this map.',
        detail: messageFor(error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(mapProvider(key)),
      ),
      _ => const StateScreen(spinner: true, message: 'Unrolling the map…'),
    };
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          children: [
            RoomTitleBar(title: summary.name, onBack: () => Navigator.of(context).pop()),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _body(MapDetail map) {
    if (!map.drawn) {
      return const StateScreen(message: 'This map is still being talked through.', detail: 'Finish it on the desktop.');
    }
    final url = seriesAssetUrl(map.picture?.seriesId, map.picture?.assetId);
    if (url == null) {
      return const StateScreen(message: 'This map has no picture yet.', detail: 'Draw it again on the desktop.');
    }
    final drawing = map.drawing;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final height = width * drawing.height / drawing.width;
        final names = letterMap(drawing, width / drawing.width);
        return InteractiveViewer(
          maxScale: 5,
          boundaryMargin: const EdgeInsets.all(40),
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(url, fit: BoxFit.fill),
                  CustomPaint(
                    painter: MapNamesPainter(names: names, drawingWidth: drawing.width),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
