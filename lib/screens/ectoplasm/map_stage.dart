import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/map_marks.dart';
import '../../ectoplasm/picture_rect.dart';
import '../../server/dto/maps.dart';
import 'map_marks_painter.dart';
import 'map_names_painter.dart';
import 'map_picture.dart';
import 'map_route_painter.dart';

/// A map as the screen itself: its picture on the void in the room over the
/// panel, its names lettered over it and [marks] with them, pinched to zoom.
///
/// Laid out by `MapFrame`: as tall as the screen, its least height the room
/// over the panel. A tap lands in drawing space through [onTap].
class MapStage extends StatefulWidget {
  const MapStage({
    super.key,
    required this.image,
    required this.drawing,
    required this.marks,
    this.focus,
    this.zoom = 2,
    this.only,
    this.onTap,
  });
  final ImageProvider image;
  final MapDrawing drawing;
  final MapMarks marks;

  /// A point to close in on, in drawing space; null shows the whole map.
  final MapPoint? focus;
  final double zoom;

  /// The one name to letter, large; null letters them all.
  final String? only;
  final ValueChanged<MapPoint>? onTap;

  @override
  State<MapStage> createState() => _MapStageState();
}

class _MapStageState extends State<MapStage> {
  final _view = TransformationController();
  bool _zoomed = false;

  @override
  void didUpdateWidget(MapStage old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) _view.value = Matrix4.identity();
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  void _settled(ScaleEndDetails _) {
    final zoomed = _view.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, box) {
        final screen = Size(box.maxWidth, box.maxHeight);
        final free = box.minHeight;
        final aspect = widget.drawing.height / widget.drawing.width;
        final focus = widget.focus;
        final rect = focus == null
            ? pictureRect(screen: screen, free: free, aspect: aspect, top: top)
            : pictureRectOn(
                screen: screen,
                free: free,
                aspect: aspect,
                focus: Offset(focus.$1 / widget.drawing.width, focus.$2 / widget.drawing.height),
                zoom: widget.zoom,
              );
        return SizedBox.fromSize(
          size: screen,
          child: InteractiveViewer(
            transformationController: _view,
            minScale: 1,
            maxScale: 5,
            // Zoomed in, what lies under the panel can be brought out of it.
            boundaryMargin: _zoomed ? EdgeInsets.only(bottom: screen.height - free) : EdgeInsets.zero,
            onInteractionEnd: _settled,
            child: SizedBox.fromSize(
              size: screen,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedPositioned.fromRect(
                    rect: rect,
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _move,
                    curve: Curves.easeOutCubic,
                    child: _picture(rect, screen),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static const _move = Duration(milliseconds: 260);

  Widget _picture(Rect rect, Size screen) {
    final drawing = widget.drawing;
    final marks = widget.marks;
    final scale = rect.width / drawing.width;
    final names = drawing.overlay ? letterMap(drawing, scale, least: 0.3, standing: marks.standing) : null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: widget.onTap == null
          ? null
          : (d) => widget.onTap!((d.localPosition.dx / scale, d.localPosition.dy / scale)),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          AnimatedSwitcher(
            duration: DsMotion.screenIn,
            layoutBuilder: (now, before) => Stack(fit: StackFit.expand, children: [...before, ?now]),
            child: MapPictureView(
              key: ValueKey(marks.night),
              image: widget.image,
              size: rect.size,
              night: marks.night,
              lights: [for (final l in marks.lights) (at: Offset(l.at.$1 * scale, l.at.$2 * scale), radius: l.radius)],
              fadeSides: rect.width < screen.width,
            ),
          ),
          CustomPaint(
            painter: MapRoutePainter(marks: marks, drawingWidth: drawing.width),
          ),
          if (names != null)
            CustomPaint(
              painter: MapNamesPainter(
                names: names,
                drawingWidth: drawing.width,
                modern: drawing.modern,
                night: marks.night,
                lights: [for (final l in marks.lights) (at: l.at, radius: l.radius / scale)],
                only: widget.only,
              ),
            ),
          CustomPaint(
            painter: MapMarksPainter(marks: marks, drawingWidth: drawing.width),
          ),
        ],
      ),
    );
  }
}
