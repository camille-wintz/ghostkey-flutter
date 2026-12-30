import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/trip_draft.dart';
import '../../server/dto/maps.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import 'map_controls.dart';
import 'map_panel.dart';
import 'map_scale_row.dart';
import 'trip_sentence.dart';

/// A journey asked for as one sentence, a blank at a time: where it leaves
/// from and where it ends — a tap on the map or a place by name — then how
/// they travel, which the book decides unless the author says.
class PlanTripPanel extends ConsumerStatefulWidget {
  const PlanTripPanel({super.key, required this.mapKey, required this.map, required this.onClose});
  final MapKey mapKey;
  final MapDetail map;
  final VoidCallback onClose;

  @override
  ConsumerState<PlanTripPanel> createState() => _PlanTripPanelState();
}

class _PlanTripPanelState extends ConsumerState<PlanTripPanel> {
  final _own = TextEditingController();

  /// The author is saying how in their own words.
  bool _writing = false;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  TripDraft get _draft => ref.read(tripDraftProvider(widget.mapKey).notifier);

  void _use(String way) {
    setState(() => _writing = false);
    _draft.setHow(way);
  }

  void _write() {
    setState(() => _writing = true);
    _own.clear();
    _draft.setHow('');
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(tripDraftProvider(widget.mapKey));
    final close = MapIconButton(icon: LucideIcons.x, label: 'Close', onPressed: widget.onClose);
    if (widget.map.drawing.places.length < 2) {
      return MapPanel(
        children: [
          MapPanelHead(
            title: 'Plan a trip',
            line: 'A trip needs two named places, and this map names fewer.',
            actions: [close],
          ),
        ],
      );
    }
    return MapPanel(
      gap: 12,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: TripSentence(draft: draft, onOpen: _draft.open),
            ),
            close,
          ],
        ),
        ...draft.placing == null ? _how(draft) : _where(draft),
      ],
    );
  }

  List<Widget> _where(TripDraftState draft) {
    final side = draft.placing!;
    final other = draft.end(side == TripSide.from ? TripSide.to : TripSide.from);
    final places = [
      for (final p in widget.map.drawing.places)
        if (other?.at != null || p.name != other?.name) p,
    ]..sort((a, b) => a.name.compareTo(b.name));
    return [
      const MapQuiet('Tap anywhere on the map, or pick a place.'),
      _Chips([
        for (final p in places)
          MapChip(
            label: placeNameCase(p.name),
            selected: draft.end(side)?.name == p.name,
            onPressed: () => _draft.setEnd((name: p.name, at: null)),
          ),
      ]),
    ];
  }

  List<Widget> _how(TripDraftState draft) {
    final run = ref.watch(mapTripRunProvider(widget.mapKey));
    final ways = ref.watch(placeIndexProvider(widget.mapKey.projectId)).value?.ways.take(12).toList() ?? const [];
    final how = draft.how.trim();
    final scaled = widget.map.across != null;
    final ask = draft.ask;
    return [
      MapQuiet(ways.isEmpty ? 'Or say how they go.' : 'Or by something from your chapters.'),
      _Chips([
        for (final way in ways)
          MapChip(
            label: way,
            selected: !_writing && way == how,
            // Pressed again, it is the book's to say.
            onPressed: () => _use(!_writing && way == how ? '' : way),
          ),
        MapChip(label: 'something else…', selected: _writing, onPressed: _write),
      ]),
      if (_writing)
        GkField(
          controller: _own,
          placeholder: 'a stolen barge, resting by day',
          autofocus: true,
          maxLength: 240,
          textInputAction: TextInputAction.done,
          onChanged: _draft.setHow,
        ),
      if (!scaled) MapScaleRow(mapKey: widget.mapKey, unit: widget.map.unit),
      if (ask == null) const MapQuiet('Pick two different places first.'),
      if (run.running) MapQuiet(run.progress?.label ?? 'Finding the way…', color: Ds.accent300),
      if (run.error case final error?) MapQuiet(error, color: Ds.attention300),
      GkButton(
        label: 'Plan this trip',
        wide: true,
        lit: true,
        busy: run.running,
        disabled: ask == null || !scaled,
        onPressed: ask == null ? null : () => ref.read(mapTripRunProvider(widget.mapKey).notifier).plan(ask),
      ),
    ];
  }
}

/// Chips wrapped over as many lines as they need, three in view and the rest
/// scrolled to, so a map of forty places still shows its map.
class _Chips extends StatelessWidget {
  const _Chips(this.chips);
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 3 * DsGeom.row + 2 * 8 + 12),
    child: SingleChildScrollView(child: Wrap(spacing: 8, runSpacing: 8, children: chips)),
  );
}
