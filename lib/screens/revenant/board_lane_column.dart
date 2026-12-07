import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../timelines/board_layout.dart';
import 'lane_group_mark.dart';
import 'lane_lines.dart';
import 'lane_point_mark.dart';

/// One timeline as a column down the board, as wide as it is given: its line and eras, its blocks,
/// and its points with their tags.
class BoardLaneColumn extends StatelessWidget {
  const BoardLaneColumn({super.key, required this.lane, required this.onPoint, required this.onGroup});

  final LaneDraw lane;
  final void Function(TimelinePoint point) onPoint;
  final void Function(GroupDraw group) onGroup;

  @override
  Widget build(BuildContext context) {
    final colour = Ds.track(lane.index);
    // The heaviest last, so a turning point's tag sits over a minor dot.
    final points = lane.points.reversed;
    return Semantics(
      label: lane.timeline.name,
      container: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: LaneLines(lane: lane, colour: colour),
          ),
          for (final group in lane.groups)
            LaneGroupMark(draw: group, tag: lane.tag, colour: colour, onTap: () => onGroup(group)),
          for (final point in points)
            LanePointMark(draw: point, tag: lane.tag, colour: colour, onTap: () => onPoint(point.point)),
        ],
      ),
    );
  }
}
