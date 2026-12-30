import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/map_marks.dart';
import '../../ectoplasm/map_places.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/new_map.dart';
import '../../ectoplasm/whereabouts.dart' show folded;
import '../../media/photo.dart';
import '../../server/dto/maps.dart';
import '../../ui/button.dart';
import '../../veil/providers.dart' show seriesAssetUrl;
import 'map_controls.dart';
import 'map_frame.dart';
import 'map_panel.dart';
import 'map_stage.dart';
import 'uncharted.dart';

/// What the new map is of (it tells the drawing what to lay out), over the
/// series' first map by night with that place lit on it when it is there; then
/// the ways in: the book, or the author's own sketch.
class NewMapStart extends ConsumerWidget {
  const NewMapStart({
    super.key,
    required this.projectId,
    required this.name,
    required this.failure,
    required this.flow,
    required this.onBack,
  });
  final String projectId;
  final TextEditingController name;
  final String? failure;
  final NewMapFlow flow;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maps = ref.watch(mapsProvider(projectId)).value ?? const <MapSummary>[];
    // The first is the world, unless the author said otherwise.
    final world = maps.isEmpty ? null : ref.watch(mapProvider((projectId: projectId, mapId: maps.first.id))).value;
    final places = [
      for (final p in world?.drawing.places ?? const <MapPlace>[])
        if (mapOf(maps, p.name) == null) p,
    ];
    return ListenableBuilder(
      listenable: name,
      builder: (context, _) {
        final named = name.text.trim();
        final ready = named.isNotEmpty;
        final place = places.where((p) => folded(p.name) == folded(named)).firstOrNull;
        return MapFrame(
          onBack: onBack,
          backLabel: 'Back to all maps',
          stage: _behind(world, place),
          panel: MapPanel(
            gap: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('A map of', style: DsStyle.ui(const DsStep(14, 20), color: Ds.mid)),
                  _NameField(controller: name),
                ],
              ),
              if (places.isNotEmpty)
                MapSideways(
                  children: [
                    for (final p in places)
                      MapChip(
                        label: placeNameCase(p.name),
                        selected: p == place,
                        onPressed: () => name.text = placeNameCase(p.name),
                      ),
                  ],
                ),
              if (failure case final failure?) MapQuiet(failure, color: Ds.attention300),
              GkButton(
                label: 'Draw it from the book',
                wide: true,
                lit: true,
                disabled: !ready,
                leading: const Icon(LucideIcons.bookOpen, size: 18),
                onPressed: () => flow.fromBook(named),
              ),
              GkButton(
                label: 'Photograph my sketch',
                variant: ButtonVariant.outline,
                wide: true,
                disabled: !ready,
                leading: const Icon(LucideIcons.camera, size: 18),
                onPressed: () => flow.sketch(PhotoSource.camera, named),
              ),
              Center(
                child: MapTextButton(
                  label: 'Choose from photos',
                  onPressed: ready ? () => flow.sketch(PhotoSource.photos, named) : null,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _behind(MapDetail? world, MapPlace? place) {
    final url = seriesAssetUrl(world?.picture?.seriesId, world?.picture?.assetId);
    if (world == null || url == null) return const UnchartedCorner();
    return MapStage(
      image: NetworkImage(url),
      drawing: world.drawing,
      marks: MapMarks(night: true, lights: [if (place != null) (at: (place.x, place.y), radius: 150)]),
      focus: place == null ? null : (place.x, place.y),
      zoom: 2.35,
      only: place == null ? null : placeNameCase(place.name),
    );
  }
}

/// The name, written large on a lit line.
class _NameField extends StatelessWidget {
  const _NameField({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    textInputAction: TextInputAction.done,
    textCapitalization: TextCapitalization.words,
    inputFormatters: [LengthLimitingTextInputFormatter(120)],
    cursorColor: Ds.accent,
    style: DsStyle.prose(const DsStep(32, 38)),
    decoration: InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 5),
      hintText: 'Your world',
      hintStyle: DsStyle.prose(const DsStep(32, 38), color: Ds.faint),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Ds.accent, width: 2)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Ds.accent, width: 2)),
    ),
  );
}
