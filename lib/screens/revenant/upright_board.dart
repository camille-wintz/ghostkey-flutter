import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../timelines/board_camera.dart';
import '../../timelines/board_layout.dart';
import '../../timelines/board_view.dart';
import '../../timelines/event_carry.dart';
import '../../timelines/lane_band.dart';
import '../../timelines/pinch.dart';
import '../../ui/hold_to_drag.dart';
import 'board_lane_column.dart';
import 'board_ruler.dart';
import 'carried_event.dart';
import 'lane_geometry.dart';

/// One timeline stood upright: time runs down the screen, the dates pinned
/// down the left, the timeline's line and its points beside them across the
/// rest of the width. It scrolls as every list on the phone does — the
/// platform's own scroll view, its fling and its edges — and a pinch brings
/// time closer; a block of close points opens on a tap. An event held lifts
/// off its date and is carried to another.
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
    required this.onMove,
  });

  final List<Timeline> timelines;

  /// The timeline shown, by its place in [timelines] — which is also the
  /// track colour it wears.
  final int lane;

  /// The open book's chapters by document id, numbered in reading order.
  final Map<String, int> chapterNumber;
  final void Function(TimelinePoint point) onPoint;

  /// An event was let go on another date. Done once the timelines have been
  /// read again, or the move refused: until then it is drawn where it was put.
  final Future<void> Function(EventCarry carry) onMove;

  @override
  State<UprightBoard> createState() => _UprightBoardState();
}

/// How near the top or bottom edge a carried event starts the board scrolling.
const double _edge = 80;

/// The fastest it scrolls then, in pixels a second.
const double _edgeSpeed = 700;

class _UprightBoardState extends State<UprightBoard> with SingleTickerProviderStateMixin {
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

  /// The event off its date: under the finger, or let go and being saved.
  EventCarry? _carry;

  /// How far down the screen the finger carrying it is; null once let go.
  double? _fingerY;
  late final _hold = DelayedMultiDragGestureRecognizer(delay: liftDelay, debugOwner: this);
  late final Ticker _edgeScroll = createTicker(_scrollAtEdge);
  Duration _edgeTick = Duration.zero;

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
    _hold.dispose();
    _edgeScroll.dispose();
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
    // A second finger doesn't zoom the board from under a carried event.
    if (_fingerY != null) return;
    if (_pinch.down(e.pointer, e.localPosition)) setState(() => _pinching = true);
  }

  void _move(PointerMoveEvent e) {
    final zoom = _pinch.move(e.pointer, e.localPosition);
    if (zoom != null) _jump(_view?.zoom(_offset, zoom.focalY, zoom.step));
  }

  void _lift(PointerEvent e) {
    if (_pinch.up(e.pointer)) setState(() => _pinching = false);
  }

  void _downOn(PointerDownEvent e, TimelinePoint point) {
    _hold
      ..onStart = ((position) => _lifted(point, position))
      ..addPointer(e);
  }

  Drag? _lifted(TimelinePoint point, Offset position) {
    final view = _view;
    if (!mounted || view == null || _pinching || _carry != null) return null;
    final placed = _tracks.expand((t) => t).where((p) => p.point.id == point.id).firstOrNull;
    if (placed == null) return null;
    final y = _screenY(position);
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _fingerY = y;
      _carry = EventCarry(point: point, from: placed.at, finger: view.cameraAt(_offset).atY(y));
      _laid = null;
    });
    return _CarryDrag(onUpdate: (position) => _carryTo(_screenY(position)), onEnd: _letGo, onCancel: _putBack);
  }

  double _screenY(Offset global) => (context.findRenderObject()! as RenderBox).globalToLocal(global).dy;

  void _carryTo(double y) {
    final view = _view, carry = _carry;
    if (!mounted || view == null || carry == null) return;
    setState(() {
      _fingerY = y;
      carry.moveTo(view.cameraAt(_offset).atY(y), view.mpp);
    });
    final atEdge = carry.travelled && _edgePull(y, view.height) != 0;
    if (atEdge && !_edgeScroll.isActive) {
      _edgeTick = Duration.zero;
      _edgeScroll.start();
    } else if (!atEdge) {
      _edgeScroll.stop();
    }
  }

  /// How hard a finger `y` down the screen pulls at an edge: -1 at the top
  /// to 1 at the bottom, 0 between them.
  static double _edgePull(double y, double height) => y < _edge
      ? -math.min(1.0, (_edge - y) / _edge)
      : y > height - _edge
      ? math.min(1.0, (y - height + _edge) / _edge)
      : 0;

  void _scrollAtEdge(Duration elapsed) {
    final scroll = _scroll, view = _view, y = _fingerY;
    if (scroll == null || !scroll.hasClients || view == null || y == null) return;
    final seconds = (elapsed - _edgeTick).inMicroseconds / Duration.microsecondsPerSecond;
    _edgeTick = elapsed;
    final to = (scroll.offset + _edgePull(y, view.height) * _edgeSpeed * seconds).clamp(0.0, view.maxOffset);
    if (to == scroll.offset) return;
    scroll.jumpTo(to);
    _carryTo(y);
  }

  Future<void> _letGo() async {
    final carry = _carry;
    if (!mounted || carry == null) return;
    // Held and let go in place: a slow tap.
    if (!carry.travelled) {
      _putBack();
      return widget.onPoint(carry.point);
    }
    if (!carry.moved) return _putBack();
    _edgeScroll.stop();
    setState(() => _fingerY = null);
    try {
      await widget.onMove(carry);
    } finally {
      _putBack();
    }
  }

  void _putBack() {
    if (!mounted) return;
    _edgeScroll.stop();
    setState(() {
      _carry = null;
      _fingerY = null;
      _laid = null;
    });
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
          // An event being carried scrolls it from the edges alone.
          physics: _pinching || _fingerY != null ? const NeverScrollableScrollPhysics() : null,
          child: SizedBox(
            height: view.contentHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(left: 0, right: 0, top: view.offsetOf(band.camera), height: band.height, child: _laid!),
                if (_carry case final carry?)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: view.offsetOf(BoardCamera(top: carry.at.toDouble(), mpp: view.mpp)),
                    height: 0,
                    child: CarriedEvent(
                      carry: carry,
                      colour: Ds.track(widget.lane),
                      below: view.cameraAt(_offset).y(carry.at) < 170,
                    ),
                  ),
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
              lifted: _carry?.point.id,
              onPoint: (point) => widget.onPoint(point),
              onDown: _downOn,
              onGroup: (group) => _jump(_view?.open(group)),
            ),
          ),
        ],
      ),
    );
    return next;
  }
}

/// One finger's carry, told to the board.
class _CarryDrag extends Drag {
  _CarryDrag({required this.onUpdate, required this.onEnd, required this.onCancel});
  final void Function(Offset global) onUpdate;
  final VoidCallback onEnd;
  final VoidCallback onCancel;

  @override
  void update(DragUpdateDetails details) => onUpdate(details.globalPosition);
  @override
  void end(DragEndDetails details) => onEnd();
  @override
  void cancel() => onCancel();
}
