import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/timelines/board_camera.dart';
import 'package:ghostkey/timelines/lane_band.dart';

void main() {
  const view = BoardCamera(top: 1000, mpp: 2);
  const height = 700.0;

  test('a band holds the view it was laid out around, two screens either side', () {
    final band = LaneBand.around(view, height);
    expect(band.height, height * 5);
    expect(band.shift(view), height * 2);
    expect(band.holds(view, height), isTrue);
  });

  test('a drag of up to a screen and a half slides the band; past it, lays out again', () {
    final band = LaneBand.around(view, height);
    expect(band.holds(view.panBy(height * 1.5), height), isTrue);
    expect(band.holds(view.panBy(-height * 1.5), height), isTrue);
    expect(band.holds(view.panBy(height * 1.6), height), isFalse);
    expect(band.holds(view.panBy(-height * 1.6), height), isFalse);
  });

  test('a zoom or a new screen height lays out again', () {
    final band = LaneBand.around(view, height);
    expect(band.holds(view.zoomAt(100, 1.01), height), isFalse);
    expect(band.holds(view, height - 1), isFalse);
  });

  test('the band laid out while pinching never holds a drag', () {
    final band = LaneBand.only(view, height);
    expect(band.shift(view), 0);
    expect(band.holds(view, height), isFalse);
  });
}
