import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/menu_sheet.dart';
import '../../ui/press.dart';
import '../../veil/map_lettering.dart';
import '../../veil/maps.dart';
import '../../veil/trip_draft.dart';
import 'map_scale_row.dart';
import 'trip_end_field.dart';

/// A journey asked for: where it leaves from and where it ends — each a place
/// of the map's or a dot put on it — and how the travellers go, in the
/// author's own words. Left empty, the planner decides from the books.
class PlanTripPanel extends ConsumerStatefulWidget {
  const PlanTripPanel({super.key, required this.mapKey, required this.map, required this.onClose});
  final MapKey mapKey;
  final MapDetail map;
  final VoidCallback onClose;

  @override
  ConsumerState<PlanTripPanel> createState() => _PlanTripPanelState();
}

class _PlanTripPanelState extends ConsumerState<PlanTripPanel> {
  late final _how = TextEditingController(text: ref.read(tripDraftProvider(widget.mapKey)).how);

  @override
  void dispose() {
    _how.dispose();
    super.dispose();
  }

  Future<void> _pickPlace(TripSide side, String label) async {
    final places = [...widget.map.drawing.places]..sort((a, b) => a.name.compareTo(b.name));
    final picked = await showMenuSheet<String>(
      context,
      title: label,
      entries: [
        for (final p in places) MenuEntry(icon: LucideIcons.mapPin, label: placeNameCase(p.name), value: p.name),
      ],
    );
    if (picked != null) ref.read(tripDraftProvider(widget.mapKey).notifier).setEnd(side, (name: picked, at: null));
  }

  void _useWay(String way) {
    _how.text = way;
    ref.read(tripDraftProvider(widget.mapKey).notifier).setHow(way);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(tripDraftProvider(widget.mapKey));
    final notifier = ref.read(tripDraftProvider(widget.mapKey).notifier);
    final run = ref.watch(mapTripRunProvider(widget.mapKey));
    final ways =
        ref.watch(placeIndexProvider(widget.mapKey.projectId)).value?.ways.take(8).toList() ?? const <String>[];
    final scaled = widget.map.across != null;
    final ask = draft.ask;
    final hint = switch (draft.placing) {
      TripSide.from => 'Tap the map where the journey starts.',
      TripSide.to => 'Now tap where it ends.',
      null => 'Pick a place by name, or use the pin to put a dot anywhere on the map.',
    };
    final italic = DsStyle.prose(const DsStep(15, 20), color: Ds.low).copyWith(fontStyle: FontStyle.italic);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text('Plan a trip', style: DsStyle.prose(DsText.title))),
            ),
            Press(
              onPressed: widget.onClose,
              semanticLabel: 'Close',
              builder: (context, pressed) => SizedBox(
                width: 44,
                height: 44,
                child: Icon(LucideIcons.x, size: 20, color: pressed ? Ds.soft : Ds.mid),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (widget.map.drawing.places.length < 2)
          Text('A trip needs two named places, and this map names fewer.', style: italic)
        else ...[
          TripEndFieldFor(
            side: TripSide.from,
            label: 'Leaving from',
            color: Ds.accent,
            draft: draft,
            onPick: _pickPlace,
            onPlace: notifier.togglePlacing,
          ),
          const SizedBox(height: 8),
          TripEndFieldFor(
            side: TripSide.to,
            label: 'Going to',
            color: Ds.attention,
            draft: draft,
            onPick: _pickPlace,
            onPlace: notifier.togglePlacing,
          ),
          const SizedBox(height: 8),
          Text(hint, style: italic),
          const SizedBox(height: 14),
          Text('How they travel', style: DsStyle.ui(const DsStep(12, 16), color: Ds.low)),
          const SizedBox(height: 4),
          GkField(
            controller: _how,
            placeholder: 'Leave it empty and let your book decide',
            maxLength: 240,
            onChanged: notifier.setHow,
          ),
          if (ways.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('From your book', style: italic),
                for (final way in ways) _WayChip(way: way, on: draft.how.trim() == way, onTap: () => _useWay(way)),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (!scaled) ...[MapScaleRow(mapKey: widget.mapKey, unit: widget.map.unit), const SizedBox(height: 12)],
          GkButton(
            label: 'Plan the trip',
            wide: true,
            busy: run.running,
            disabled: ask == null || !scaled,
            leading: const Icon(LucideIcons.route, size: 18),
            onPressed: ask == null ? null : () => ref.read(mapTripRunProvider(widget.mapKey).notifier).plan(ask),
          ),
          if (run.running)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                run.progress?.label ?? 'Finding the way…',
                textAlign: TextAlign.center,
                style: italic.copyWith(color: Ds.accent300),
              ),
            ),
          if (run.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(run.error!, style: DsStyle.ui(DsText.ui, color: Ds.attention300)),
            ),
        ],
      ],
    );
  }
}

/// [TripEndField] wired to one side of the draft.
class TripEndFieldFor extends StatelessWidget {
  const TripEndFieldFor({
    super.key,
    required this.side,
    required this.label,
    required this.color,
    required this.draft,
    required this.onPick,
    required this.onPlace,
  });
  final TripSide side;
  final String label;
  final Color color;
  final TripDraftState draft;
  final Future<void> Function(TripSide side, String label) onPick;
  final ValueChanged<TripSide> onPlace;

  @override
  Widget build(BuildContext context) => TripEndField(
    label: label,
    end: draft.end(side),
    color: color,
    placing: draft.placing == side,
    onPick: () => onPick(side, label),
    onPlace: () => onPlace(side),
  );
}

class _WayChip extends StatelessWidget {
  const _WayChip({required this.way, required this.on, required this.onTap});
  final String way;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onTap,
    semanticLabel: way,
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: on ? Ds.accentMix(15) : (pressed ? Ds.veilHi : Ds.veil),
        borderRadius: BorderRadius.circular(DsGeom.radius),
        boxShadow: on ? [BoxShadow(color: Ds.accentMix(35), blurRadius: 12)] : null,
      ),
      // Centred without growing: a chip is as wide as its word.
      child: Center(
        widthFactor: 1,
        child: Text(
          way,
          style: DsStyle.ui(const DsStep(14, 20), color: on ? Ds.accent : Ds.mid, weight: FontWeight.w500),
        ),
      ),
    ),
  );
}
