import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../timelines/board_layout.dart';
import 'lane_geometry.dart';

/// What sits under a lane's marks: its line, and its eras as soft bands on
/// the line with their names written up beside them.
class LaneLines extends StatelessWidget {
  const LaneLines({super.key, required this.lane, required this.colour});

  final LaneDraw lane;
  final Color colour;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: LaneGeometry.lineX - 1,
        top: lane.lineY0,
        width: 2,
        height: (lane.lineY1 - lane.lineY0).clamp(0, double.infinity),
        child: DecoratedBox(
          decoration: BoxDecoration(color: colour.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(1)),
        ),
      ),
      for (final era in lane.eras) ...[
        Positioned(
          left: LaneGeometry.lineX - 9,
          top: era.y0,
          width: 18,
          height: (era.y1 - era.y0).clamp(4, double.infinity),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colour.withValues(alpha: 0.18),
              border: Border.all(color: colour.withValues(alpha: 0.28)),
              borderRadius: BorderRadius.circular(DsGeom.radius),
              boxShadow: [BoxShadow(color: colour.withValues(alpha: 0.18), blurRadius: 10)],
            ),
          ),
        ),
        if (era.y1 - era.y0 > era.name.length * 7.5 + 12)
          Positioned(
            left: 0,
            top: era.y0,
            width: 18,
            height: era.y1 - era.y0,
            child: Center(
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  era.name,
                  maxLines: 1,
                  style: DsStyle.prose(
                    DsText.body,
                    color: colour,
                  ).copyWith(fontSize: 15, height: 1.2, fontStyle: FontStyle.italic),
                ),
              ),
            ),
          ),
      ],
    ],
  );
}
