import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../timelines/board_layout.dart';
import 'lane_geometry.dart';

/// The dates down the left of the board: a mark each step, the months and
/// years in the serif, the rest small. Pinned while the lanes scroll across,
/// on a step darker than the board so it reads as the margin, not a lane.
class BoardRuler extends StatelessWidget {
  const BoardRuler({super.key, required this.marks});

  final List<RulerMark> marks;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ColoredBox(
      color: Ds.sunk,
      child: SizedBox(
        width: LaneGeometry.ruler,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final mark in marks) ...[
              Positioned(
                right: 0,
                top: mark.y - 0.5,
                width: mark.major ? 14 : 6,
                height: 1,
                child: ColoredBox(color: Ds.mid.withValues(alpha: mark.major ? 0.8 : 0.45)),
              ),
              Positioned(
                left: 8,
                right: mark.major ? 16 : 8,
                top: mark.y - 10,
                height: 20,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    mark.label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: mark.major
                        ? DsStyle.prose(
                            DsText.body,
                            color: Ds.hi,
                          ).copyWith(fontSize: 14, height: 1.2, fontStyle: FontStyle.italic)
                        : DsStyle.ui(DsText.eyebrow, color: Ds.low),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
