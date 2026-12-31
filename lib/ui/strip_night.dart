import 'package:flutter/painting.dart';

import '../ds/tokens.dart';

// The night a strip's drawing stands on (Revenant's timelines, Mara's plots):
// the window with some of the thing's own colour in it, and a moon behind the
// moment it turns on.

/// How tall a strip is over its card.
const double stripHeight = 68;

/// The window with [amount] of [hue] in it.
Color stripTint(Color hue, double amount) => Color.lerp(Ds.void_, hue, amount)!;

/// The ground itself, which an unfilled mark is filled with.
Color stripGround(Color hue) => stripTint(hue, 0.20);

void paintStripNight(Canvas canvas, Size size, Color hue, Offset moon) {
  canvas.clipRect(Offset.zero & size);
  canvas.drawRect(Offset.zero & size, Paint()..color = stripGround(hue));
  final halo = stripTint(hue, 0.34);
  canvas.drawCircle(moon, 72, Paint()..color = halo.withValues(alpha: 0.55));
  canvas.drawCircle(moon, 46, Paint()..color = halo);
}
