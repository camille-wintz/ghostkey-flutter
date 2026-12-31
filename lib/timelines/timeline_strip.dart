import '../core/story_time.dart';
import '../server/dto/timelines.dart';
import 'board_layout.dart';

// What a timeline's card in the room's list draws and says: pure, no Flutter.
// Every strip shares one calendar, so threads that happen together line up
// down the list. The web's mirror is board/timelineStrip.ts.

/// The air kept at each end of a strip, as a fraction of its width.
const double _inset = 0.06;

/// `x` is across the strip, 0 to 1. `big` is a turning point; `open` has no
/// date yet.
typedef StripPoint = ({double x, bool big, bool open});

class TimelineStrip {
  const TimelineStrip({required this.points, required this.eras, required this.from, required this.to, required this.moon});

  /// Left to right.
  final List<StripPoint> points;
  final List<({double from, double to})> eras;

  /// Where the line starts and ends.
  final double from;
  final double to;

  /// Where the moon stands: behind the first of the heaviest events.
  final double moon;
}

/// One strip a timeline, in the list's order.
List<TimelineStrip> timelineStrips(List<Timeline> timelines) {
  // A timeline with no date at all is on no calendar: its events are only in
  // order, and would drag the others' calendar back to year 1.
  final dated = [for (final t in timelines) t.points.any((p) => p.at != null)];
  final tracks = [
    for (final (i, t) in timelines.indexed) dated[i] ? placePoints(t.points) : const <Placed>[],
  ];
  final extent = boardExtent(timelines, tracks);

  double at(int time) {
    if (extent == null || extent.max == extent.min) return 0.5;
    return _across((time - extent.min) / (extent.max - extent.min));
  }

  return [
    for (final (lane, t) in timelines.indexed)
      () {
        // Its own events, and those another timeline shares onto it.
        final placed = [
          for (final (home, track) in tracks.indexed)
            for (final p in track)
              if (home == lane || p.point.alsoOn.contains(t.id)) p,
        ]..sort((a, b) => a.at.compareTo(b.at));
        final onCalendar = placed.isNotEmpty || t.eras.isNotEmpty;
        return _strip(
          onCalendar
              ? [for (final p in placed) (x: at(p.at), weight: p.point.weight, open: p.hollow)]
              : [
                  for (final (i, p) in t.points.indexed)
                    (
                      x: t.points.length == 1 ? 0.5 : _across(i / (t.points.length - 1)),
                      weight: p.weight,
                      open: true,
                    ),
                ],
          [for (final e in t.eras) (from: at(e.at), to: at(e.endAt))],
        );
      }(),
  ];
}

double _across(double fraction) => _inset + fraction * (1 - 2 * _inset);

TimelineStrip _strip(List<({double x, int weight, bool open})> points, List<({double from, double to})> eras) {
  final ends = [for (final p in points) p.x, for (final e in eras) ...[e.from, e.to]]..sort();
  var moon = ends.isEmpty ? 0.5 : (ends.first + ends.last) / 2;
  var heaviest = 0;
  for (final p in points) {
    if (p.weight > heaviest) (moon, heaviest) = (p.x, p.weight);
  }
  return TimelineStrip(
    points: [for (final p in points) (x: p.x, big: p.weight >= 3, open: p.open)],
    eras: eras,
    // Nothing on it yet: a bare line, waiting.
    from: ends.isEmpty ? _inset : ends.first,
    to: ends.isEmpty ? 1 - _inset : ends.last,
    moon: moon,
  );
}

/// "January to December", or in years where the timeline runs longer than one
/// or is only known by them; null while nothing on it is dated.
String? timelineSpan(Timeline timeline) {
  TimelinePoint? first, last;
  for (final p in timeline.points) {
    if (p.at == null) continue;
    if (first == null || p.at! < first.at!) first = p;
    if (last == null || p.at! > last.at!) last = p;
  }
  if (first == null || last == null) return null;
  final a = toParts(first.at!), b = toParts(last.at!);
  final inMonths =
      last.at! - first.at! < 365 * minutesPerDay &&
      // October to the next October is a year, not a month.
      (a.month != b.month || a.year == b.year) &&
      first.precision != Precision.year &&
      last.precision != Precision.year;
  String said(int at) => inMonths ? formatMonth(at) : formatDate(at, Precision.year);
  final from = said(first.at!), to = said(last.at!);
  return from == to ? from : '$from to $to';
}

int undatedCount(Timeline timeline) => timeline.points.where((p) => p.at == null).length;
