import '../core/story_time.dart';
import '../server/dto/timelines.dart';

/// How finely a carried event lands at a zoom of `mpp` minutes a pixel: the
/// hour or day once one is wide enough to aim at, else the month, else the
/// year. The desk's rule (ghost-key src/revenant/utils/boardGeometry.ts).
Precision snapUnit(double mpp) {
  if (60 / mpp >= 24) return Precision.hour;
  if (minutesPerDay / mpp >= 1.4) return Precision.day;
  if (365 * minutesPerDay / mpp >= 40) return Precision.month;
  return Precision.year;
}

/// `at` rounded to the nearest whole `unit`.
int snapTo(double at, Precision unit) {
  final down = truncate(at.floor(), unit);
  final up = step(down, unit, 1);
  return at - down < up - at ? down : up;
}

/// Pixels a finger may drift and still be holding the event where it was.
const double _still = 6;

/// An event lifted off the board by a finger: the date it would land on, as
/// the finger moves or the board scrolls under it.
class EventCarry {
  /// Lifted from `from`, the moment it is drawn at (an undated event has only
  /// a drawn one), by a finger resting on the moment `finger`.
  EventCarry({required this.point, required this.from, required double finger})
    : _grip = from - finger,
      _at = from,
      _precision = point.precision;

  final TimelinePoint point;
  final int from;

  /// From the finger to the event, in minutes: it is held where it was
  /// touched, and never jumps to the fingertip.
  final double _grip;

  int _at;
  int get at => _at;
  Precision _precision;
  Precision get precision => _precision;

  bool _away = false;
  bool _travelled = false;

  /// It is off the date it came from; let go now, it stays there.
  bool get moved => _away && (point.at == null || _at != point.at);

  /// It has been off its spot at any time: a hold that never was is a tap.
  bool get travelled => _travelled;

  /// The date it would land on; null while it has none.
  String? get date => !_away && point.at == null ? null : formatDate(_at, _precision);

  /// The finger is over the moment `finger`, at `mpp` minutes a pixel.
  void moveTo(double finger, double mpp) {
    final to = finger + _grip;
    _away = (to - from).abs() / mpp >= _still;
    if (!_away) {
      _at = from;
      _precision = point.precision;
      return;
    }
    _travelled = true;
    _precision = snapUnit(mpp);
    _at = snapTo(to, _precision);
  }
}
