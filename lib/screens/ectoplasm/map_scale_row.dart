import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../server/errors.dart';
import '../../server/maps/api.dart';
import '../../ui/button.dart';
import '../../ui/field.dart';
import '../../ui/press.dart';
import '../../ectoplasm/maps.dart';
import '../../ectoplasm/trip_words.dart';

/// How wide the map is in the world — asked once, before the first trip can
/// be timed.
class MapScaleRow extends ConsumerStatefulWidget {
  const MapScaleRow({super.key, required this.mapKey, required this.unit});
  final MapKey mapKey;
  final MapUnit unit;

  @override
  ConsumerState<MapScaleRow> createState() => _MapScaleRowState();
}

class _MapScaleRowState extends ConsumerState<MapScaleRow> {
  final _across = TextEditingController();
  late MapUnit _unit = widget.unit;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _across.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final across = double.tryParse(_across.text.replaceAll(',', '.').trim());
    if (across == null || across <= 0) {
      setState(() => _error = 'Give the width as a number.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await setMapScale(widget.mapKey.projectId, widget.mapKey.mapId, across: across, unit: _unit);
      ref.invalidate(mapProvider(widget.mapKey));
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How wide is this map?',
          style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
        ),
        Text('From its left edge to its right, so the way can be timed.', style: DsStyle.ui(DsText.ui, color: Ds.mid)),
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 110,
              child: GkField(
                controller: _across,
                placeholder: '400',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
            const SizedBox(width: 8),
            for (final u in MapUnit.values)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Press(
                  onPressed: () => setState(() => _unit = u),
                  semanticLabel: unitWords(u),
                  builder: (context, pressed) => Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: u == _unit ? Ds.accentMix(15) : Ds.veil,
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                    ),
                    child: Text(unitWords(u), style: DsStyle.ui(DsText.ui, color: u == _unit ? Ds.accent : Ds.mid)),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        GkButton(label: 'Save the width', onPressed: _save, busy: _saving, variant: ButtonVariant.outline),
        if (_error != null) Text(_error!, style: DsStyle.ui(DsText.ui, color: Ds.attention300)),
      ],
    ),
  );
}
