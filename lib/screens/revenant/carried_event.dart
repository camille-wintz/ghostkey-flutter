import 'package:flutter/material.dart';

import '../../core/story_time.dart';
import '../../ds/tokens.dart';
import '../../timelines/event_carry.dart';
import 'lane_geometry.dart';

/// The event under the finger: a lit line across the board at the date it
/// would land on, and that date written large, clear of the hand, over the
/// event's name and the date it is leaving. Zero tall, laid at its moment.
class CarriedEvent extends StatelessWidget {
  const CarriedEvent({super.key, required this.carry, required this.colour, required this.below});

  final EventCarry carry;
  final Color colour;

  /// Written under the line: there is no room over it, near the top.
  final bool below;

  /// From the line to the card, so the fingertip hides neither.
  static const double _clear = 30;
  static const double _dot = 18;

  @override
  Widget build(BuildContext context) {
    final point = carry.point;
    final date = carry.date;
    final was = point.at == null
        ? 'It had no date'
        : carry.moved
        ? 'Was ${formatDate(point.at!, point.precision)}'
        : 'Move it up or down to change the date';
    final glow = [BoxShadow(color: colour.withValues(alpha: 0.6), blurRadius: 14, spreadRadius: 2)];
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -1,
            height: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(color: colour, boxShadow: glow),
            ),
          ),
          Positioned(
            left: LaneGeometry.ruler + LaneGeometry.lineX - _dot / 2,
            top: -_dot / 2,
            width: _dot,
            height: _dot,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: colour, boxShadow: glow),
            ),
          ),
          Positioned(
            left: LaneGeometry.ruler + LaneGeometry.tagX,
            right: 16,
            top: below ? _clear : null,
            bottom: below ? null : _clear,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: Ds.raiseLit,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: colour.withValues(alpha: 0.28), blurRadius: 24)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    date ?? 'Not dated yet',
                    style: DsStyle.prose(
                      DsText.display,
                      color: date == null ? Ds.attention300 : Ds.hi,
                    ).copyWith(fontSize: 26, height: 1.15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    point.bare ? (point.chapter?.title ?? 'Chapter') : point.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(DsText.ui, color: Ds.soft),
                  ),
                  const SizedBox(height: 2),
                  Text(was, style: DsStyle.ui(DsText.eyebrow, color: Ds.low)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
