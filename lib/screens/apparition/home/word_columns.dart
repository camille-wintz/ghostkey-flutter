import 'package:flutter/material.dart';

import '../../../core/dates.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../rewards/ledger.dart';

/// How tall the busiest column can stand.
const double _room = 170;

/// The row naming the dashed line.
const double _key = 16;

/// Headroom for a full column's figure.
const double _figures = 26;
const double _labels = 28;
const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 14, 16, 14);

/// The word ledger as glowing columns, a column a day (a month, for the
/// year). A day that reached the target burns gold and gives off its light;
/// today is the accent, lit softly; the rest are quiet wash, an empty one a
/// sliver so the span still reads as its days. They rise into place on
/// arrival, and the target is a dashed line across them.
///
/// Gold, not the accent, for a day that counted: a reading is one of the few
/// things allowed to carry colour. The desk's WordChart.
class WordColumns extends StatelessWidget {
  const WordColumns({super.key, required this.columns, required this.range, required this.target});

  /// Oldest first; the last is the current day or month.
  final List<WordColumn> columns;
  final WordRange range;

  /// Words a day; draws the line on a daily span.
  final int? target;

  static final double height = _key + _figures + _room + _labels + _padding.vertical;

  @override
  Widget build(BuildContext context) {
    final scale = columnScale(columns, range, target);
    final last = columns.length - 1;
    final gap = switch (range) {
      WordRange.week => 8.0,
      WordRange.month => 2.0,
      WordRange.year => 5.0,
    };
    // A phone is too narrow to name thirty days or print twelve figures.
    final labelEvery = range == WordRange.month ? 5 : 1;
    final week = range == WordRange.week;

    Widget across(CrossAxisAlignment align, Widget Function(int i, WordColumn column) cell) => Row(
      crossAxisAlignment: align,
      children: [
        for (final (i, column) in columns.indexed) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: cell(i, column)),
        ],
      ],
    );

    return Container(
      height: height,
      padding: _padding,
      decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
      child: Column(
        children: [
          SizedBox(height: _key, child: scale.target == null ? null : const _TargetKey()),
          SizedBox(
            height: _figures + _room,
            child: Stack(
              children: [
                if (scale.target case final share?)
                  Positioned(left: 0, right: 0, bottom: share * _room, child: ExcludeSemantics(child: _TargetLine())),
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 900),
                    curve: const Cubic(0.16, 1, 0.3, 1),
                    builder: (context, risen, _) => across(
                      CrossAxisAlignment.end,
                      (i, c) => _Column(
                        column: c,
                        range: range,
                        height: (c.written / scale.max * _room * risen).clamp(3, _room).toDouble(),
                        current: i == last,
                        showFigure: week,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: _labels,
            child: ExcludeSemantics(
              child: across(
                CrossAxisAlignment.end,
                (i, c) => (last - i) % labelEvery != 0
                    ? const SizedBox.shrink()
                    // A two-figure date is wider than one of thirty columns.
                    : OverflowBox(
                        minWidth: 0,
                        maxWidth: 48,
                        alignment: Alignment.bottomCenter,
                        child: Text(
                          c.label,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          textScaler: TextScaler.noScaling,
                          style: DsStyle.ui(
                            week ? const DsStep(12, 16) : const DsStep(10, 14),
                            color: i == last
                                ? Ds.accent
                                : c.met
                                ? Ds.attention300
                                : Ds.low,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column({
    required this.column,
    required this.range,
    required this.height,
    required this.current,
    required this.showFigure,
  });
  final WordColumn column;
  final WordRange range;
  final double height;
  final bool current;
  final bool showFigure;

  @override
  Widget build(BuildContext context) {
    final met = column.met;
    final when = range == WordRange.year ? column.label : dayLabel(column.key);
    return Semantics(
      label: '$when: ${plural(column.written, 'word')}${met ? ', target reached' : ''}',
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (showFigure && column.written > 0)
            SizedBox(
              height: 22,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatWords(column.written),
                  style: DsStyle.prose(
                    const DsStep(14, 18),
                    color: met
                        ? Ds.attention300
                        : current
                        ? Ds.accent300
                        : Ds.low,
                  ),
                ),
              ),
            ),
          Container(
            height: height,
            decoration: BoxDecoration(
              color: met ? null : (current ? Ds.accentMix(35) : Ds.veilHi),
              gradient: met
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Ds.attention400, Ds.ledgerRoot],
                    )
                  : null,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(showFigure ? 10 : 4),
                bottom: Radius.circular(showFigure ? 4 : 2),
              ),
              boxShadow: [
                if (met)
                  BoxShadow(color: Ds.attentionMix(42), blurRadius: showFigure ? 24 : 8)
                else if (current)
                  // Outside only: the fill is translucent and would show it.
                  BoxShadow(color: Ds.accentMix(42), blurRadius: 16, blurStyle: BlurStyle.outer),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The daily target, dashed across the chart.
class _TargetLine extends StatelessWidget {
  const _TargetLine();

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(double.infinity, 1), painter: _Dashes(Ds.attentionMix(50)));
}

/// What the dashes are, at the head of the panel: on the line itself the name
/// landed on the figure of a first day just short of the target.
class _TargetKey extends StatelessWidget {
  const _TargetKey();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: CustomPaint(size: const Size(20, 1), painter: _Dashes(Ds.attentionMix(50))),
        ),
        Text(
          'TARGET',
          textScaler: TextScaler.noScaling,
          style: DsStyle.ui(const DsStep(10, 12), color: Ds.attention400),
        ),
      ],
    ),
  );
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 14) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 6, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
