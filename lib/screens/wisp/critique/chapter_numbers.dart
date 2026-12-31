import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// Every chapter's number on one line, scrolled sideways, with "All" for the
/// full list staying put at its end. The one picked is brought to the middle.
class ChapterNumbers extends StatefulWidget {
  const ChapterNumbers({
    super.key,
    required this.count,
    required this.picked,
    required this.onPick,
    required this.onAll,
  });

  /// How many chapters the book has.
  final int count;

  /// Zero-based place in the book; drawn one-based.
  final int picked;
  final ValueChanged<int> onPick;
  final VoidCallback onAll;

  /// The room above and below the numbers that the picked one's glow needs,
  /// inside this widget because a scroller clips it.
  static const double glowRoom = 14;

  @override
  State<ChapterNumbers> createState() => _ChapterNumbersState();
}

class _ChapterNumbersState extends State<ChapterNumbers> {
  static const double _gap = 8;
  static const double _step = DsGeom.row + _gap;
  static const double _fade = 20;

  ScrollController? _scroll;

  double get _length => widget.count * _step;

  double _middle(double viewport) {
    final furthest = math.max(0.0, _length - viewport);
    return (widget.picked * _step + DsGeom.row / 2 - viewport / 2).clamp(0.0, furthest);
  }

  @override
  void didUpdateWidget(ChapterNumbers old) {
    super.didUpdateWidget(old);
    if (old.picked == widget.picked && old.count == widget.count) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = _scroll;
      if (!mounted || scroll == null || !scroll.hasClients) return;
      final target = _middle(scroll.position.viewportDimension);
      if (MediaQuery.disableAnimationsOf(context)) return scroll.jumpTo(target);
      scroll.animateTo(target, duration: DsMotion.duration, curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: DsGeom.row + ChapterNumbers.glowRoom * 2,
    child: Row(
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _length),
            child: LayoutBuilder(builder: (context, box) => _numbers(box.maxWidth)),
          ),
        ),
        _Chip(label: 'All', semanticLabel: 'All chapters', on: false, onPressed: widget.onAll, wide: true),
      ],
    ),
  );

  Widget _numbers(double width) {
    final scroll = _scroll ??= ScrollController(initialScrollOffset: _middle(width));
    return AnimatedBuilder(
      animation: scroll,
      builder: (context, child) {
        // A side fades only while there are more numbers past it.
        final at = scroll.hasClients ? scroll.offset : scroll.initialScrollOffset;
        final before = (at / _fade).clamp(0.0, 1.0);
        final after = ((_length - width - at) / _fade).clamp(0.0, 1.0);
        final edge = math.min(0.5, _fade / width);
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            colors: [
              Colors.black.withValues(alpha: 1 - before),
              Colors.black,
              Colors.black,
              Colors.black.withValues(alpha: 1 - after),
            ],
            stops: [0, edge, 1 - edge, 1],
          ).createShader(rect),
          child: child,
        );
      },
      child: ListView.builder(
        controller: scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: ChapterNumbers.glowRoom),
        itemExtent: _step,
        itemCount: widget.count,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(right: _gap),
          child: _Chip(
            label: '${i + 1}',
            semanticLabel: 'Chapter ${i + 1}',
            on: i == widget.picked,
            onPressed: () => widget.onPick(i),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.semanticLabel,
    required this.on,
    required this.onPressed,
    this.wide = false,
  });
  final String label;
  final String semanticLabel;
  final bool on;
  final VoidCallback onPressed;
  final bool wide;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: semanticLabel,
    builder: (context, pressed) => Semantics(
      selected: on,
      child: AnimatedContainer(
        duration: DsMotion.duration,
        width: wide ? null : DsGeom.row,
        height: DsGeom.row,
        padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 0),
        decoration: BoxDecoration(
          color: on ? Ds.accent : (pressed ? Ds.veilHi : Ds.veil),
          borderRadius: BorderRadius.circular(DsGeom.radius),
          boxShadow: [if (on) BoxShadow(color: Ds.accentMix(42), blurRadius: 14)],
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: DsStyle.ui(wide ? DsText.ui : DsText.body, color: on ? Ds.void_ : Ds.mid, weight: FontWeight.w600),
          ),
        ),
      ),
    ),
  );
}
