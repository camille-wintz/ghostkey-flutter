import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/trip_words.dart';
import '../../server/dto/maps.dart';

/// A trip as one line: each part as long as it takes, a jump a lit ring
/// between them, and the parts named under it.
class TripBar extends StatelessWidget {
  const TripBar({super.key, required this.result});
  final MapTripResult result;

  /// More parts than this are counted, not named.
  static const _named = 2;

  @override
  Widget build(BuildContext context) {
    final parts = result.fragments;
    final travelled = parts.where((f) => !f.jump).toList();
    final longest = travelled.fold(0.0, (most, f) => f.days > most ? f.days : most);
    final words = DsStyle.ui(DsText.ui, color: Ds.soft, weight: FontWeight.w500);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Row(
            spacing: 5,
            children: [
              for (final f in parts)
                if (f.jump)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Ds.accent200, width: 3),
                      boxShadow: [BoxShadow(color: Ds.accentMix(60), blurRadius: 12, blurStyle: BlurStyle.outer)],
                    ),
                  )
                else
                  Expanded(
                    // Never so short that a stretch goes missing.
                    flex: longest <= 0 ? 1 : (f.days / longest * 1000).round().clamp(60, 1000),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(color: Ds.accent, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
            ],
          ),
        ),
        if (travelled.length > _named)
          Text('${travelled.length} stretches, the longest ${_longest(travelled)}', style: words)
        else if (travelled.isEmpty)
          Text(parts.map((f) => f.way).join(', '), style: words)
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 12,
            children: [
              for (final f in travelled)
                Flexible(
                  child: Text(partWords(f), maxLines: 2, overflow: TextOverflow.ellipsis, style: words),
                ),
            ],
          ),
      ],
    );
  }

  String _longest(List<MapTripFragment> parts) => partWords(parts.reduce((a, b) => b.days > a.days ? b : a));
}
