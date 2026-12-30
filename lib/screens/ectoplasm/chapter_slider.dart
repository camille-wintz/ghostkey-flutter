import 'package:flutter/material.dart';

import '../../ds/tokens.dart';

/// The book's chapters as one line to drag along: one thumb for a chapter,
/// two for a range. A press on the line brings the nearer thumb.
class ChapterSlider extends StatefulWidget {
  const ChapterSlider({super.key, required this.count, required this.at, this.until, required this.onAt, this.onUntil});
  final int count;

  /// The chapter shown, or one end of the range.
  final int at;

  /// The range's other end; null for one chapter.
  final int? until;
  final ValueChanged<int> onAt;
  final ValueChanged<int>? onUntil;

  @override
  State<ChapterSlider> createState() => _ChapterSliderState();
}

class _ChapterSliderState extends State<ChapterSlider> {
  static const _thumb = 22.0;
  bool _movingUntil = false;

  double _x(int i, double width) =>
      widget.count <= 1 ? _thumb / 2 : _thumb / 2 + i * (width - _thumb) / (widget.count - 1);

  void _take(double dx, double width) {
    final until = widget.until;
    _movingUntil = until != null && (dx - _x(until, width)).abs() < (dx - _x(widget.at, width)).abs();
    _move(dx, width);
  }

  void _move(double dx, double width) {
    if (widget.count <= 1) return;
    final i = ((dx - _thumb / 2) / (width - _thumb) * (widget.count - 1)).round().clamp(0, widget.count - 1);
    if (i == (_movingUntil ? widget.until : widget.at)) return;
    _movingUntil ? widget.onUntil?.call(i) : widget.onAt(i);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      final until = widget.until;
      final at = _x(widget.at, width);
      final other = until == null ? 0.0 : _x(until, width);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _take(d.localPosition.dx, width),
        onHorizontalDragStart: (d) => _take(d.localPosition.dx, width),
        onHorizontalDragUpdate: (d) => _move(d.localPosition.dx, width),
        child: SizedBox(
          height: DsGeom.row,
          child: Stack(
            children: [
              _line(0, width, Ds.raise),
              _line(at < other ? at : other, at < other ? other : at, Ds.accent),
              _placed(at, widget.at, until == null ? 'Chapter' : 'One end of the range', widget.onAt),
              if (until != null) _placed(other, until, 'The other end of the range', widget.onUntil!),
            ],
          ),
        ),
      );
    },
  );

  Widget _line(double from, double to, Color color) => Positioned(
    left: from,
    width: to - from,
    top: 20,
    height: 4,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
    ),
  );

  Widget _placed(double x, int i, String label, ValueChanged<int> onPick) => Positioned(
    left: x - _thumb / 2,
    top: 11,
    child: Semantics(
      slider: true,
      label: label,
      value: '${i + 1} of ${widget.count}',
      increasedValue: '${(i + 2).clamp(1, widget.count)}',
      decreasedValue: '${i.clamp(1, widget.count)}',
      onIncrease: () => onPick((i + 1).clamp(0, widget.count - 1)),
      onDecrease: () => onPick((i - 1).clamp(0, widget.count - 1)),
      child: Container(
        width: _thumb,
        height: _thumb,
        decoration: BoxDecoration(
          color: Ds.accent,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Ds.accentMix(60), blurRadius: 14)],
        ),
      ),
    ),
  );
}
