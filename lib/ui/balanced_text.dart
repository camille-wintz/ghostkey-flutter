import 'package:flutter/widgets.dart';

/// Centred words broken into lines of about the same length, as CSS's
/// `text-wrap: balance` does: the narrowest width that takes no more lines
/// than the full one, so no line is left holding a single word.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: _balancedWidth(context, box.maxWidth)),
      child: Text(text, textAlign: TextAlign.center, style: style),
    ),
  );

  double _balancedWidth(BuildContext context, double full) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: full);
    final lines = painter.computeLineMetrics().length;
    var fits = full;
    if (lines > 1) {
      // Never narrower than the longest word, which would break inside it.
      var tooNarrow = painter.minIntrinsicWidth;
      while (fits - tooNarrow > 1) {
        final width = (fits + tooNarrow) / 2;
        painter.layout(maxWidth: width);
        if (painter.computeLineMetrics().length > lines) {
          tooNarrow = width;
        } else {
          fits = width;
        }
      }
    }
    painter.dispose();
    return fits.ceilToDouble().clamp(0, full);
  }
}
