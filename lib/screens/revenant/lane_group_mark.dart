import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../timelines/board_layout.dart';
import 'lane_geometry.dart';

/// Points too close to tell apart, as one bar on the line from the first to
/// the last with how many it holds, and — where it had room — a tag with the
/// dates and chapters it spans. A tap pulls it apart.
class LaneGroupMark extends StatelessWidget {
  const LaneGroupMark({super.key, required this.draw, required this.tag, required this.colour, required this.onTap});

  final GroupDraw draw;
  final Color colour;
  final VoidCallback onTap;

  /// How wide a tag runs, as the lane measured it.
  final double tag;

  @override
  Widget build(BuildContext context) {
    const pad = 9.0;
    final barTop = draw.y0 - pad;
    final barHeight = draw.y1 - draw.y0 + pad * 2;
    final mid = (draw.y0 + draw.y1) / 2;
    return Positioned(
      left: 0,
      right: 0,
      top: barTop,
      height: barHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: LaneGeometry.lineX - 8,
            top: 0,
            bottom: 0,
            width: 16,
            child: Semantics(
              button: true,
              label: '${draw.count} events, ${draw.date}. Zoom in.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: draw.hollow ? Ds.void_ : colour,
                    border: draw.hollow ? Border.all(color: colour, width: 2) : null,
                    borderRadius: BorderRadius.circular(DsGeom.radiusRound),
                    boxShadow: [
                      BoxShadow(color: Ds.void_, spreadRadius: 3),
                      if (!draw.hollow) BoxShadow(color: colour.withValues(alpha: 0.5), blurRadius: 8, spreadRadius: 2),
                    ],
                  ),
                  child: barHeight >= 22
                      ? Text(
                          '${draw.count}',
                          style: DsStyle.ui(
                            DsText.eyebrow,
                            color: draw.hollow ? colour : Ds.void_,
                            weight: FontWeight.w700,
                          ).copyWith(fontSize: 10.5, height: 1),
                        )
                      : null,
                ),
              ),
            ),
          ),
          if (draw.labelled) ...[
            Positioned(
              left: LaneGeometry.lineX + 11,
              top: mid - barTop - 0.5,
              child: Container(
                width: LaneGeometry.tagX - LaneGeometry.lineX - 13,
                height: 1,
                color: colour.withValues(alpha: 0.55),
              ),
            ),
            Positioned(
              left: LaneGeometry.tagX,
              top: mid - barTop - LaneGeometry.markBox / 2,
              height: LaneGeometry.markBox,
              width: tag,
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        draw.date.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DsStyle.ui(
                          DsText.eyebrow,
                          color: colour,
                          weight: FontWeight.w600,
                        ).copyWith(fontSize: 10.5, height: 1.2),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${draw.count} events',
                        style: DsStyle.prose(
                          DsText.body,
                          color: Ds.soft,
                        ).copyWith(fontSize: 16, height: 1.2, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
