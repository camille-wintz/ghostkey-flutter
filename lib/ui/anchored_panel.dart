import 'package:flutter/material.dart';

import '../ds/tokens.dart';

/// The margin the panel keeps off the screen's edges.
const double _margin = 10;

/// Air between the control and the panel it unfolded from.
const double _gap = 6;

/// A room's own list, unfolded from the control that opened it.
///
/// It grows out of its anchor rather than arriving from an edge: the chevron
/// under a title is the hinge, so the panel scales up out of that title's own
/// line and fades as it goes, then folds back into it. That is what makes the
/// chevron mean anything — a mark pointing down over a surface that slid in
/// from the left was the tell that the control and the panel were two
/// different ideas wearing one gesture.
///
/// A route rather than an overlay, so Android's back closes the panel before
/// it leaves the room, and the room underneath keeps everything it was
/// holding: nothing about the editor's field or the thread's scroll is rebuilt
/// while the list is open.
Future<T?> showAnchoredPanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required String label,

  /// The control it unfolds from, in global coordinates. Null when there is no
  /// control to unfold from — a room with nothing selected opening its own
  /// list — and the panel then grows from the top of the screen instead.
  Rect? anchor,

  /// A dropdown of a few rows rather than a long list: as wide as its control,
  /// as tall as its rows, and above the control when that is where the room is.
  bool fit = false,
}) {
  final above = fit && _opensAbove(context, anchor);
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: true,
    barrierLabel: label,
    barrierColor: const Color(0x8C000000),
    transitionDuration: DsMotion.screenIn,
    pageBuilder: (context, _, _) => _Panel(
      anchor: anchor,
      fit: fit,
      above: above,
      child: Builder(builder: builder),
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(curved),
          // Along the panel's near edge, over the middle of what opened it: the
          // growth reads as coming out of the control, not out of the screen.
          alignment: Alignment(fit ? 0 : _originX(context, anchor), above ? 1 : -1),
          child: child,
        ),
      );
    },
  );
}

/// Whether a dropdown has more room over its control than under it, once the
/// control is far enough down that the rows may not fit below.
bool _opensAbove(BuildContext context, Rect? anchor) =>
    anchor != null && anchor.bottom > MediaQuery.sizeOf(context).height * 0.6;

/// The anchor's centre as a fraction of the panel's width, in `Alignment`'s
/// -1..1. Centred when there is no anchor.
double _originX(BuildContext context, Rect? anchor) {
  if (anchor == null) return 0;
  final width = MediaQuery.sizeOf(context).width - 2 * _margin;
  if (width <= 0) return 0;
  return (((anchor.center.dx - _margin) / width) * 2 - 1).clamp(-1.0, 1.0);
}

/// Where a control sits on the screen, for a panel to unfold from — null while
/// the control is not mounted, which is the case a caller passes straight on.
Rect? anchorRectOf(GlobalKey key) {
  final box = key.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// The surface: hung under the anchor and run to the bottom of the screen,
/// because what it holds is a list long enough to need the room. A [fit] one
/// hugs its rows instead.
class _Panel extends StatelessWidget {
  const _Panel({required this.anchor, required this.fit, required this.above, required this.child});
  final Rect? anchor;
  final bool fit;
  final bool above;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final top = (anchor?.bottom ?? padding.top) + _gap;
    final surface = Material(
      color: Ds.panel,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsGeom.radius),
        side: BorderSide(color: Ds.edgeHi),
      ),
      child: child,
    );
    if (!fit) {
      return Padding(padding: EdgeInsets.fromLTRB(_margin, top, _margin, _margin + padding.bottom), child: surface);
    }
    final screen = MediaQuery.sizeOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        anchor?.left ?? _margin,
        above ? _margin + padding.top : top,
        anchor == null ? _margin : screen.width - anchor!.right,
        above ? screen.height - anchor!.top + _gap : _margin + padding.bottom,
      ),
      child: Align(alignment: above ? Alignment.bottomCenter : Alignment.topCenter, child: surface),
    );
  }
}
