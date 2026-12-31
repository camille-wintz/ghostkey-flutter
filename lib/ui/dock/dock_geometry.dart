import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';

// What the dock's pieces share — the bar, what stands beside it, and what a
// room raises over it.

const double dockHeight = 64;
const double dockMargin = 12;
const double dockPad = 4;

/// The corner of what sits inside a dock surface: its own, less the padding.
const double dockInnerRadius = DsGeom.radius - dockPad;

/// The dock floats over the lists, so it is a full step up from the window:
/// `surf` is the canvas's name for it, but on this app's darker ramp that step
/// does not show.
final Color dockGround = Ds.raise;

/// The ease the lit ground slides on and the menu rises on.
const Curve dockEase = Cubic(0.16, 1, 0.3, 1);

/// How far the dock floats off the screen's edge, clear of the system's bar.
double dockFloat(BuildContext context) {
  final system = MediaQuery.paddingOf(context).bottom;
  return system + 8 < 20 ? 20 : system + 8;
}
