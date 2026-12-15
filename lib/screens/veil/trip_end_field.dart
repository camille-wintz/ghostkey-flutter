import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';
import '../../veil/map_lettering.dart';
import '../../veil/trip_draft.dart';

/// One end of a trip: a place picked by name, or — with the pin — a dot put
/// on the map by the next tap on the picture.
class TripEndField extends StatelessWidget {
  const TripEndField({
    super.key,
    required this.label,
    required this.end,
    required this.color,
    required this.placing,
    required this.onPick,
    required this.onPlace,
  });
  final String label;
  final TripEnd? end;
  final Color color;
  final bool placing;
  final VoidCallback onPick;
  final VoidCallback onPlace;

  @override
  Widget build(BuildContext context) {
    final end = this.end;
    // A dot's words are a phrase, not a name.
    final shown = end == null || end.at != null ? end?.name : placeNameCase(end.name);
    return Row(
      children: [
        Expanded(
          child: Press(
            onPressed: onPick,
            semanticLabel: '$label: ${shown ?? 'pick a place'}',
            builder: (context, pressed) => AnimatedContainer(
              duration: DsMotion.duration,
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: pressed ? Ds.raise : Ds.surf,
                borderRadius: BorderRadius.circular(DsGeom.radius),
              ),
              child: Row(
                children: [
                  Dot(color: end == null ? Ds.edgeHi : color, size: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: DsStyle.ui(const DsStep(12, 16), color: Ds.low)),
                        Text(
                          shown ?? (placing ? 'Tap the map…' : 'Pick a place'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsStyle.ui(DsText.body, color: end == null ? Ds.mid : Ds.hi, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Icon(LucideIcons.chevronDown, size: 16, color: Ds.low),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Press(
          onPressed: onPlace,
          semanticLabel: '$label: place it on the map',
          builder: (context, pressed) => AnimatedContainer(
            duration: DsMotion.duration,
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: placing ? Ds.accentMix(16) : (pressed ? Ds.raise : Ds.surf),
              borderRadius: BorderRadius.circular(DsGeom.radius),
              boxShadow: placing ? [BoxShadow(color: Ds.accentMix(40), blurRadius: 16)] : null,
            ),
            child: Icon(LucideIcons.mapPin, size: 19, color: Ds.accent),
          ),
        ),
      ],
    );
  }
}
