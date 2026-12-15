import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../ui/dot.dart';
import '../../veil/map_lettering.dart';
import '../../veil/trip_words.dart';

/// One part of a trip: from where to where and how, how long it takes, and
/// the ground it crosses in order. A jump crosses none.
class TripFragmentView extends StatelessWidget {
  const TripFragmentView({super.key, required this.fragment, required this.unit, required this.alone});
  final MapTripFragment fragment;
  final MapUnit unit;

  /// The trip's only part: its ends, way and time are already the card's.
  final bool alone;

  @override
  Widget build(BuildContext context) {
    final f = fragment;
    final grounds = DsStyle.ui(const DsStep(14, 20), color: Ds.mid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!alone)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 6), child: Dot(size: 8)),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: '${placeNameCase(f.from)} to ${placeNameCase(f.to)}',
                    style: DsStyle.ui(const DsStep(14, 20), color: Ds.ink),
                    children: [
                      TextSpan(
                        text: ' · ${f.way}, ${durationWords(f.days, fragmentHours(f))}',
                        style: DsStyle.prose(const DsStep(15, 20), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        if (!f.jump)
          Padding(
            padding: EdgeInsets.only(left: alone ? 0 : 16, top: alone ? 0 : 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final leg in f.legs)
                  Text.rich(
                    TextSpan(
                      text: legWords(leg.ground, distanceWords(leg.distance, unit)),
                      style: grounds,
                      children: [
                        if (leg.name != null)
                          TextSpan(
                            text: ' · ${placeNameCase(leg.name!)}',
                            style: grounds.copyWith(color: Ds.low),
                          ),
                      ],
                    ),
                  ),
                if (f.fords > 0)
                  Text(
                    f.fords == 1 ? '1 river to ford' : '${f.fords} rivers to ford',
                    style: grounds.copyWith(color: Ds.low),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
