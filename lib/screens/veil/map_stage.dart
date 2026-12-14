import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/maps.dart';
import '../../veil/map_lettering.dart';
import '../../veil/map_marks.dart';
import 'map_marks_painter.dart';
import 'map_names_painter.dart';

/// A map's picture, its names lettered over it and [marks] over those,
/// pinched to zoom. A tap lands in drawing space through [onTap] — only while
/// an end of a trip is being placed.
class MapStage extends StatefulWidget {
  const MapStage({super.key, required this.url, required this.drawing, required this.marks, this.onTap});
  final String url;
  final MapDrawing drawing;
  final MapMarks marks;
  final ValueChanged<MapPoint>? onTap;

  @override
  State<MapStage> createState() => _MapStageState();
}

class _MapStageState extends State<MapStage> with SingleTickerProviderStateMixin {
  // A lit thing breathes: opacity and a little size over 7.5 s.
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 7500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _breath.value = 0.5;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final drawing = widget.drawing;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final height = width * drawing.height / drawing.width;
        final scale = width / drawing.width;
        final names = drawing.overlay ? letterMap(drawing, scale) : null;
        final picture = SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(widget.url, fit: BoxFit.fill),
              if (names != null)
                CustomPaint(
                  painter: MapNamesPainter(names: names, drawingWidth: drawing.width, modern: drawing.modern),
                ),
              AnimatedBuilder(
                animation: _breath,
                builder: (context, _) => CustomPaint(
                  painter: MapMarksPainter(
                    marks: widget.marks,
                    drawingWidth: drawing.width,
                    breath: Curves.easeInOut.transform(_breath.value),
                  ),
                ),
              ),
            ],
          ),
        );
        return ColoredBox(
          color: Ds.sunk,
          child: InteractiveViewer(
            constrained: false,
            minScale: 1,
            maxScale: 5,
            child: SizedBox(
              width: width,
              height: height < box.maxHeight ? box.maxHeight : height,
              child: Align(
                alignment: Alignment.center,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: widget.onTap == null
                      ? null
                      : (d) => widget.onTap!((d.localPosition.dx / scale, d.localPosition.dy / scale)),
                  child: picture,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
