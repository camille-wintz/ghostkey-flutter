import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../veil/map_lettering.dart';
import '../../veil/roster.dart';

/// Who a chapter leaves at one place: their dots, their names, the place.
class WhereaboutsRow extends StatelessWidget {
  const WhereaboutsRow({super.key, required this.names, required this.colors, required this.place, this.lead = false});
  final List<String> names;
  final List<Color> colors;
  final String place;

  /// The place most people stand: set on the surface step.
  final bool lead;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: lead ? Ds.surf : null, borderRadius: BorderRadius.circular(DsGeom.radius)),
    child: Row(
      children: [
        SizedBox(
          width: 12.0 + (colors.length.clamp(1, 3) - 1) * 9,
          height: 12,
          child: Stack(
            children: [
              for (var i = 0; i < colors.length.clamp(1, 3); i++)
                Positioned(
                  left: i * 9.0,
                  child: Dot(color: colors[i], size: 12),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                names.map(titleCase).join(', '),
                style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
              ),
              Text(placeNameCase(place), style: DsStyle.ui(DsText.ui, color: Ds.mid)),
            ],
          ),
        ),
      ],
    ),
  );
}
