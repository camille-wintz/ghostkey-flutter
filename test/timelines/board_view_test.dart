import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/story_time.dart';
import 'package:ghostkey/timelines/board_camera.dart';
import 'package:ghostkey/timelines/board_layout.dart';
import 'package:ghostkey/timelines/board_view.dart';
import 'package:ghostkey/timelines/pinch.dart';

void main() {
  const extent = (min: 0, max: 100000);
  const height = 700.0;

  test('a scroll offset and a moment map both ways, and the board starts fitted', () {
    final view = BoardView(extent: extent, height: height);
    final fit = BoardCamera.fit(extent, height).clamp(extent, height);
    expect(view.cameraAt(view.initialOffset).top, closeTo(fit.top, 1e-6));
    expect(view.offsetOf(view.cameraAt(250)), closeTo(250, 1e-6));
    expect(view.contentHeight, view.maxOffset + height);
  });

  test('the scroll ends are the camera clamp', () {
    final view = BoardView(extent: extent, height: height);
    final top = view.cameraAt(0);
    final bottom = view.cameraAt(view.maxOffset);
    expect(top.clamp(extent, height).top, closeTo(top.top, 1e-6));
    expect(bottom.clamp(extent, height).top, closeTo(bottom.top, 1e-6));
  });

  test('a pinch holds the moment under the fingers still', () {
    final view = BoardView(extent: extent, height: height);
    const offset = 100.0;
    const focalY = 300.0;
    final before = view.cameraAt(offset).atY(focalY);
    final next = view.zoom(offset, focalY, 1.5);
    expect(view.cameraAt(next).atY(focalY), closeTo(before, 1e-3));
    expect(view.mpp, lessThan(BoardCamera.fit(extent, height).mpp));
  });

  test('two fingers make a pinch; spreading them is a step over one', () {
    final pinch = Pinch();
    expect(pinch.down(1, const Offset(100, 300)), isFalse);
    expect(pinch.move(1, const Offset(100, 320)), isNull);
    expect(pinch.down(2, const Offset(100, 420)), isTrue);
    final zoom = pinch.move(2, const Offset(100, 520))!;
    expect(zoom.step, closeTo(2, 1e-9));
    expect(zoom.focalY, 420);
    expect(pinch.up(1), isTrue);
    expect(pinch.active, isFalse);
  });

  test('every month on the ruler is named, whatever day its first mark falls on', () {
    final from = fromParts(year: 1888, month: 9, day: 1).toDouble();
    final marks = rulerMarks(BoardCamera(top: from, mpp: 14 * minutesPerDay / 70), 700);
    for (final month in ['Sep', 'Oct', 'Nov', 'Dec', 'Jan']) {
      expect(marks.where((m) => m.label.endsWith(' $month') && m.major), hasLength(1), reason: month);
    }
  });
}
