import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import '../../corkboard/block_face.dart';
import '../../corkboard/board_editor.dart';
import '../../corkboard/board_math.dart';
import '../../ds/tokens.dart';
import 'board_scene.dart';

/// How much world lies past the blocks on every side, to pan into.
const _room = 1600.0;

/// The board under the finger: pan, pinch, tap to pick, hold a block and
/// drag to carry its branch. The world frame is fixed when the board opens
/// (and only grows), so a move never shifts the page under the finger.
class BoardViewer extends StatefulWidget {
  const BoardViewer({
    super.key,
    required this.editor,
    required this.faces,
    required this.heights,
    required this.onTap,
    required this.onGrow,
  });
  final BoardEditor editor;
  final Map<String, BlockFace> faces;
  final Map<String, double> heights;
  final void Function(String id) onTap;
  final void Function(String id) onGrow;

  @override
  State<BoardViewer> createState() => BoardViewerState();
}

class BoardViewerState extends State<BoardViewer> {
  final _camera = TransformationController();
  Rect? _frame;
  Size _viewport = Size.zero;

  /// A held block and how far it has been carried, before the drop.
  (String, Offset)? _drag;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Rect _bounds() {
    final b = boundsOf(widget.editor.blocks, widget.heights);
    return Rect.fromLTRB(b.x, b.y, b.right, b.bottom);
  }

  Rect _frameFor() {
    final b = _bounds();
    final want = b.inflate(_room);
    final have = _frame;
    return have == null ? want : have.expandToInclude(b.inflate(sceneMargin));
  }

  /// Fit the board's width to the screen, top first.
  void _look(Size viewport) {
    final frame = _frame!;
    final b = _bounds();
    final scale = widget.editor.blocks.isEmpty ? 0.8 : ((viewport.width - 32) / math.max(b.width, 1)).clamp(0.35, 1.0);
    final x = (b.left - frame.left) * scale - (viewport.width - b.width * scale) / 2;
    final y = (b.top - frame.top) * scale - 120;
    _camera.value = Matrix4.identity()
      ..translateByDouble(-x, -y, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  double get _scale => _camera.value.getMaxScaleOnAxis();

  /// The world point at the middle of the screen — where a new note lands.
  Offset centre() {
    final local = _camera.toScene(_viewport.center(Offset.zero));
    return local + (_frame?.topLeft ?? Offset.zero);
  }

  /// Bring a block into view if it is off screen.
  void reveal(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final block = widget.editor.blocks.where((b) => b.id == id).firstOrNull;
      final frame = _frame;
      if (block == null || frame == null || !mounted) return;
      final s = _scale;
      final at = (Offset(block.x, block.y) - frame.topLeft) * s;
      final shown = _camera.toScene(Offset.zero) * s;
      final rect = Rect.fromLTWH(shown.dx, shown.dy, _viewport.width, _viewport.height).deflate(60);
      if (rect.contains(at)) return;
      final m = Matrix4.identity()
        ..translateByDouble(-(at.dx - _viewport.width / 3), -(at.dy - _viewport.height / 3), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
      _camera.value = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final first = _frame == null;
    _frame = _frameFor();
    final blocks = switch (_drag) {
      (final id, final by) => moveBranchBy(editor.blocks, id, by.dx, by.dy),
      null => editor.blocks,
    };

    return LayoutBuilder(
      builder: (context, box) {
        _viewport = box.biggest;
        if (first) {
          final viewport = _viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _look(viewport);
          });
        }
        return DecoratedBox(
          decoration: BoxDecoration(color: Ds.void_),
          child: InteractiveViewer(
            transformationController: _camera,
            constrained: false,
            minScale: 0.25,
            maxScale: 2,
            boundaryMargin: const EdgeInsets.all(400),
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => editor.pick(null),
                    child: ListenableBuilder(
                      listenable: _camera,
                      // Below half size the grid runs together into a wash;
                      // the bare ground reads better there.
                      builder: (context, grid) => Opacity(opacity: _scale < 0.5 ? 0 : 1, child: grid),
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _DotGrid(origin: _frame!.topLeft)),
                      ),
                    ),
                  ),
                ),
                BoardScene(
                  frame: _frame,
                  blocks: blocks,
                  faces: widget.faces,
                  heights: widget.heights,
                  picked: editor.picked,
                  onTap: widget.onTap,
                  onGrow: _drag == null ? widget.onGrow : null,
                  onDrag: (id, by) => setState(() => _drag = (id, by)),
                  onDragEnd: () {
                    final drag = _drag;
                    setState(() => _drag = null);
                    if (drag != null) editor.moveBy(drag.$1, drag.$2.dx, drag.$2.dy);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The board's ground: a dot every 22 world units, at a whisper — the marks
/// are the only light on it.
class _DotGrid extends CustomPainter {
  _DotGrid({required this.origin});
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Ds.accentMix(8)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const step = 22.0;
    final startX = -(origin.dx % step), startY = -(origin.dy % step);
    final points = <Offset>[
      for (var x = startX; x < size.width; x += step)
        for (var y = startY; y < size.height; y += step) Offset(x, y),
    ];
    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(_DotGrid old) => old.origin != origin;
}
