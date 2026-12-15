import 'package:flutter/material.dart';

import '../../ds/tokens.dart';

/// The book's chapters as a row of dots: tap one, or drag along the row. The
/// chapters in view are lit; the one the arrows move is the largest.
class ChapterStrip extends StatelessWidget {
  const ChapterStrip({
    super.key,
    required this.count,
    required this.first,
    required this.last,
    required this.current,
    required this.onPick,
  });
  final int count;
  final int first;
  final int last;

  /// The end the author is moving.
  final int current;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      int indexAt(double dx) => count <= 1 ? 0 : (dx / box.maxWidth * (count - 1)).round().clamp(0, count - 1);
      return Semantics(
        slider: true,
        label: 'Chapter',
        value: '${current + 1} of $count',
        increasedValue: '${(current + 2).clamp(1, count)}',
        decreasedValue: '${current.clamp(1, count)}',
        onIncrease: () => onPick((current + 1).clamp(0, count - 1)),
        onDecrease: () => onPick((current - 1).clamp(0, count - 1)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => onPick(indexAt(d.localPosition.dx)),
          onHorizontalDragUpdate: (d) => onPick(indexAt(d.localPosition.dx)),
          child: SizedBox(
            height: 32,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(color: Ds.surf, borderRadius: BorderRadius.circular(1)),
                  ),
                ),
                for (var i = 0; i < count; i++) _placed(i, box.maxWidth),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Each chapter at its share of the width; a long book's dots shrink so
  /// they never touch.
  Widget _placed(int i, double width) {
    final end = i == current;
    final inside = i >= first && i <= last;
    final room = count <= 1 ? 6.0 : (width - 14) / (count - 1) - 1;
    final small = room.clamp(2.0, 6.0);
    final size = end ? 14.0 : (inside && last > first ? (small + 3).clamp(3.0, 9.0) : small);
    final x = count <= 1 ? width / 2 : 7 + i * (width - 14) / (count - 1);
    return Positioned(
      left: x - size / 2,
      top: 16 - size / 2,
      child: _dot(size, end: end, inside: inside, i: i),
    );
  }

  Widget _dot(double size, {required bool end, required bool inside, required int i}) {
    final color = end || inside ? Ds.accent : (i < first ? Ds.accent600 : Ds.edgeHi);
    return AnimatedContainer(
      duration: DsMotion.duration,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: end || inside ? [BoxShadow(color: Ds.accentMix(70), blurRadius: end ? 12 : 6)] : null,
      ),
    );
  }
}
