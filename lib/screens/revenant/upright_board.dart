import 'package:flutter/material.dart';

import '../../server/dto/timelines.dart';
import '../../timelines/board_camera.dart';
import '../../timelines/board_layout.dart';
import '../../timelines/board_view.dart';
import '../../timelines/lane_band.dart';
import '../../timelines/pinch.dart';
import 'board_lane_column.dart';
import 'board_ruler.dart';
import 'lane_geometry.dart';

/// One timeline stood upright: time runs down the screen, the dates pinned
/// down the left, the timeline's line and its points beside them across the
/// rest of the width. It scrolls as every list on the phone does — the
/// platform's own scroll view, its fling and its edges — and a pinch brings
/// time closer; a block of close points opens on a tap.
///
/// The other timelines are in the room's list, one at a time: the points
/// they share onto this one are drawn here, labelled.
class UprightBoard extends StatefulWidget {
  const UprightBoard({
    super.key,
    required this.timelines,
    required this.lane,
    required this.chapterNumber,
    required this.onPoint,
  });

  final List<Timeline> timelines;

  /// The timeline shown, by its place in [timelines] — which is also the
  /// track colour it wears.
  final int lane;

  /// The open book's chapters by document id, numbered in reading order.
  final Map<String, int> chapterNumber;
  final void Function(TimelinePoint point) onPoint;

  @override
  State<UprightBoard> createState() => _UprightBoardState();
}

class _UprightBoardState extends State<UprightBoard> {
  late List<List<Placed>> _tracks;
  late Map<String, int> _marks;
  BoardExtent? _extent;
  BoardView? _view;
  ScrollController? _scroll;
  final _pinch = Pinch();
  bool _pinching = false;
  LaneBand? _band;
  double? _bandWidth;
  Widget? _laid;

  @override
  void initState() {
    super.initState();
    _place();
  }

  @override
  void didUpdateWidget(UprightBoard old) {
    super.didUpdateWidget(old);
    if (old.timelines == widget.timelines && old.chapterNumber == widget.chapterNumber && old.lane == widget.lane) {
      return;
    }
    _place();
  }

  void _place() {
    _tracks = placeAll(widget.timelines);
    _marks = chapterMarks(_tracks, widget.chapterNumber);
    _extent = laneExtent(widget.timelines, _tracks, widget.lane);
    _band = null;
    _laid = null;
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  double get _offset {
    final scroll = _scroll;
    return scroll != null && scroll.hasClients ? scroll.offset : _view!.initialOffset;
  }

  /// The scroll moved. Nothing is rebuilt while the view stays inside the
  /// laid-out band — the scroll view slides it — only when it nears its edge.
  void _scrolled() {
    final view = _view, band = _band;
    if (view == null || band == null || !band.holds(view.cameraAt(_offset), view.height)) setState(() {});
  }

  void _down(PointerDownEvent e) {
    if (_pinch.down(e.pointer, e.localPosition)) setState(() => _pinching = true);
  }

  void _move(PointerMoveEvent e) {
    final zoom = _pinch.move(e.pointer, e.localPosition);
    if (zoom != null) _jump(_view?.zoom(_offset, zoom.focalY, zoom.step));
  }

  void _lift(PointerEvent e) {
    if (_pinch.up(e.pointer)) setState(() => _pinching = false);
  }

  /// The zoom changed: the board's height with it, and the offset to `to`.
  void _jump(double? to) {
    final scroll = _scroll;
    if (to == null || scroll == null || !scroll.hasClients) return;
    setState(() {});
    scroll.jumpTo(to);
  }

  /// The view for this height and story, kept on the same moment when either
  /// changes (a rotation, the timelines reloading).
  BoardView _viewFor(BoardExtent extent, double height) {
    final old = _view;
    if (old != null && old.height == height && old.extent == extent) return old;
    final view = BoardView(extent: extent, height: height, camera: old?.cameraAt(_offset));
    _view = view;
    _band = null;
    final scroll = _scroll;
    if (scroll != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients) scroll.jumpTo(view.initialOffset);
      });
    }
    return view;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final extent = _extent;
      if (extent == null || box.maxHeight <= 0) return const SizedBox.shrink();
      final view = _viewFor(extent, box.maxHeight);
      final scroll = _scroll ??= ScrollController(initialScrollOffset: view.initialOffset)..addListener(_scrolled);
      final band = _bandFor(view, view.cameraAt(_offset), box.maxWidth);

      return Listener(
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _lift,
        onPointerCancel: _lift,
        child: SingleChildScrollView(
          controller: scroll,
          // Two fingers zoom; the scroll lets go of the one it was dragging.
          physics: _pinching ? const NeverScrollableScrollPhysics() : null,
          child: SizedBox(
            height: view.contentHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(left: 0, right: 0, top: view.offsetOf(band.camera), height: band.height, child: _laid!),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// The band the lane is laid out over, laid out again — and [_laid] built
  /// again — only when the view has left it or the zoom is changing.
  LaneBand _bandFor(BoardView view, BoardCamera camera, double width) {
    final band = _band;
    if (band != null && _laid != null && width == _bandWidth && !_pinching && band.holds(camera, view.height)) {
      return band;
    }
    final next = _pinching ? LaneBand.only(camera, view.height) : LaneBand.around(camera, view.height);
    final laneWidth = width - LaneGeometry.ruler;
    final lane = layoutLane(
      timelines: widget.timelines,
      tracks: _tracks,
      marks: _marks,
      camera: next.camera,
      height: next.height,
      lane: widget.lane,
      alone: true,
      tag: LaneGeometry.tagFor(laneWidth),
    );
    _band = next;
    _bandWidth = width;
    _laid = RepaintBoundary(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BoardRuler(marks: rulerMarks(next.camera, next.height)),
          Expanded(
            child: BoardLaneColumn(
              lane: lane,
              onPoint: (point) => widget.onPoint(point),
              onGroup: (group) => _jump(_view?.open(group)),
            ),
          ),
        ],
      ),
    );
    return next;
  }
}
