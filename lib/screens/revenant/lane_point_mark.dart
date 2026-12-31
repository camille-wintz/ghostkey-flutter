import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../timelines/board_layout.dart';
import 'lane_geometry.dart';

/// One point on a lane: a dot on the line (hollow while undated, numbered
/// for the first event a chapter tells) and, where it had room, a stem out
/// to its tag — the date in the lane's colour over its name.
class LanePointMark extends StatelessWidget {
  const LanePointMark({
    super.key,
    required this.draw,
    required this.tag,
    required this.colour,
    required this.onTap,
    required this.onDown,
    this.lifted = false,
  });

  final PointDraw draw;
  final Color colour;
  final VoidCallback onTap;

  /// A finger landed on it: the board's to turn into a lift, since a mark
  /// can leave the tree while its event is still being carried.
  final PointerDownEventListener onDown;

  /// Its event is being carried; what stays here is where it came from.
  final bool lifted;

  /// How wide a tag runs, as the lane measured it.
  final double tag;

  @override
  Widget build(BuildContext context) {
    final d = draw.dot;
    const mid = LaneGeometry.markBox / 2;
    final stemFrom = LaneGeometry.lineX + d / 2 + 3;
    return Positioned(
      left: 0,
      right: 0,
      top: draw.y - mid,
      height: LaneGeometry.markBox,
      child: Opacity(opacity: lifted ? 0.35 : 1, child: _mark(d, mid, stemFrom)),
    );
  }

  Widget _mark(double d, double mid, double stemFrom) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: LaneGeometry.lineX - d / 2 - 8,
        top: mid - d / 2 - 8,
        child: _touch(
          Padding(
            padding: const EdgeInsets.all(8),
            child: _Dot(size: d, colour: colour, hollow: draw.hollow, number: draw.number),
          ),
        ),
      ),
      if (draw.labelled) ...[
        Positioned(
          left: stemFrom,
          top: mid - 0.5,
          child: Container(width: LaneGeometry.tagX - stemFrom - 2, height: 1, color: colour.withValues(alpha: 0.55)),
        ),
        Positioned(
          left: LaneGeometry.tagX,
          top: 0,
          bottom: 0,
          width: tag,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _touch(_Tag(draw: draw, colour: colour)),
          ),
        ),
      ],
    ],
  );

  Widget _touch(Widget child) => Listener(
    onPointerDown: onDown,
    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child),
  );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.colour, required this.hollow, required this.number});
  final double size;
  final Color colour;
  final bool hollow;
  final int? number;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: hollow ? Ds.void_ : colour,
      border: hollow ? Border.all(color: colour, width: 2) : null,
      boxShadow: [
        BoxShadow(color: Ds.void_, spreadRadius: 3),
        if (!hollow) BoxShadow(color: colour.withValues(alpha: 0.55), blurRadius: 8, spreadRadius: 3),
      ],
    ),
    child: number == null
        ? null
        : Text(
            '$number',
            style: DsStyle.ui(
              DsText.eyebrow,
              color: Ds.void_,
              weight: FontWeight.w700,
            ).copyWith(fontSize: number! > 99 ? 8 : 10.5, height: 1),
          ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.draw, required this.colour});
  final PointDraw draw;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final bright = draw.point.weight >= 3 || draw.number != null;
    final titleStyle = draw.prose
        ? DsStyle.prose(DsText.body, color: bright ? Ds.hi : Ds.soft).copyWith(
            fontSize: draw.size,
            height: 1.2,
            fontStyle: draw.number != null ? FontStyle.italic : FontStyle.normal,
          )
        : DsStyle.ui(DsText.ui, color: bright ? Ds.hi : Ds.soft).copyWith(fontSize: draw.size, height: 1.25);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            draw.date.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DsStyle.ui(
              DsText.eyebrow,
              color: colour,
              weight: FontWeight.w600,
            ).copyWith(fontSize: 10.5, height: 1.2),
          ),
          const SizedBox(height: 2),
          Text(draw.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: titleStyle),
        ],
      ),
    );
  }
}
