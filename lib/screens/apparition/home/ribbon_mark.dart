import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';

/// The snippet's ribbon, as the desk's chapter margin draws it: gold, and lit.
/// [height] sizes it; it keeps its own proportions.
class RibbonMark extends StatelessWidget {
  const RibbonMark({super.key, this.height = 16, this.color, this.glow = true});
  final double height;
  final Color? color;
  final bool glow;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(height * 16 / 22, height), painter: _Ribbon(color ?? Ds.attention400, glow));
}

class _Ribbon extends CustomPainter {
  const _Ribbon(this.color, this.glow);
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height * 17 / 22)
      ..lineTo(0, size.height)
      ..close();
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Ribbon old) => old.color != color || old.glow != glow;
}
