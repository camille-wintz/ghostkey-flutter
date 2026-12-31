import 'dart:math' as math;

import '../core/story_time.dart';
import '../server/dto/timelines.dart';
import 'board_camera.dart';

// What the upright board draws for one camera: pure, no Flutter. The desk's
// board (ghost-key src/revenant/utils/boardLanes.ts) turned on its side —
// time runs down, each timeline is a column — with the same rules: a dot a
// point, the first event a chapter tells wears its number, points too close
// to tell apart fold into one block, and a label is drawn only where it has
// room, most important first.

/// Points nearer than this on a lane, in pixels, are drawn as one block.
const double groupGap = 24;

/// A tag's width beside its dot, in pixels, where the lane is no wider than
/// the desk's.
const double tagWidth = 124;

/// One step between undated points with no dated neighbour on one side.
const int _looseStep = minutesPerDay;

const int _year = 365 * minutesPerDay;

/// A point where it is drawn: its own time, or — undated — a place between
/// its dated neighbours, spaced evenly. `hollow` says which.
typedef Placed = ({TimelinePoint point, int at, bool hollow});

List<Placed> placePoints(List<TimelinePoint> points) {
  final out = <Placed>[];
  var i = 0;
  while (i < points.length) {
    final point = points[i];
    if (point.at != null) {
      out.add((point: point, at: point.at!, hollow: false));
      i++;
      continue;
    }
    var j = i;
    while (j < points.length && points[j].at == null) {
      j++;
    }
    final before = out.isEmpty ? null : out.last.at;
    final after = j < points.length ? points[j].at : null;
    final n = j - i;
    for (var k = 0; k < n; k++) {
      final at = before != null && after != null
          ? before + ((after - before) * (k + 1)) ~/ (n + 1)
          : before != null
          ? before + _looseStep * (k + 1)
          : after != null
          ? after - _looseStep * (n - k)
          : _looseStep * (i + k);
      out.add((point: points[i + k], at: at, hollow: true));
    }
    i = j;
  }
  return out;
}

class EraDraw {
  const EraDraw({required this.name, required this.y0, required this.y1});
  final String name;
  final double y0;
  final double y1;
}

class PointDraw {
  const PointDraw({
    required this.point,
    required this.y,
    required this.hollow,
    required this.dot,
    required this.number,
    required this.title,
    required this.date,
    required this.prose,
    required this.size,
    required this.labelled,
  });

  final TimelinePoint point;
  final double y;
  final bool hollow;

  /// The dot's diameter.
  final double dot;

  /// The chapter number the dot wears, for the first event a chapter tells.
  final int? number;
  final String title;
  final String date;
  final bool prose;
  final double size;

  /// Whether its tag had room; a point without one is a dot alone.
  final bool labelled;
}

class GroupDraw {
  const GroupDraw({
    required this.points,
    required this.times,
    required this.y0,
    required this.y1,
    required this.date,
    required this.hollow,
    required this.labelled,
  });

  final List<TimelinePoint> points;

  /// Each point's drawn moment, in order: what pulling the block apart reads.
  final List<int> times;
  final double y0;
  final double y1;
  final String date;
  final bool hollow;
  final bool labelled;

  int get count => points.length;
}

class LaneDraw {
  const LaneDraw({
    required this.timeline,
    required this.index,
    required this.lineY0,
    required this.lineY1,
    required this.eras,
    required this.points,
    required this.groups,
    required this.tag,
  });

  final Timeline timeline;

  /// Its place in the stack; its colour is the track slot this picks.
  final int index;
  final double lineY0;
  final double lineY1;
  final List<EraDraw> eras;
  final List<PointDraw> points;
  final List<GroupDraw> groups;

  /// How wide its tags were measured at.
  final double tag;
}

class RulerMark {
  const RulerMark({required this.y, required this.label, required this.major});
  final double y;
  final String label;

  /// A month or a year begins here.
  final bool major;
}

/// Every timeline's points, placed once: the camera moves, the placing doesn't.
List<List<Placed>> placeAll(List<Timeline> timelines) => [for (final t in timelines) placePoints(t.points)];

/// The earliest and latest moment any point or era sits at; null on an empty board.
BoardExtent? boardExtent(List<Timeline> timelines, List<List<Placed>> tracks) {
  final times = <int>[
    for (final track in tracks)
      for (final p in track) ...[p.at, p.point.endAt ?? p.at],
    for (final t in timelines)
      for (final e in t.eras) ...[e.at, e.endAt],
  ];
  if (times.isEmpty) return null;
  return (min: times.reduce(math.min), max: times.reduce(math.max));
}

/// The earliest and latest moment drawn on one lane — its own points and
/// eras, and the points other timelines share onto it; null when it is empty.
BoardExtent? laneExtent(List<Timeline> timelines, List<List<Placed>> tracks, int lane) {
  final id = timelines[lane].id;
  final times = <int>[
    for (final (home, track) in tracks.indexed)
      for (final p in track)
        if (home == lane || p.point.alsoOn.contains(id)) ...[p.at, p.point.endAt ?? p.at],
    for (final e in timelines[lane].eras) ...[e.at, e.endAt],
  ];
  if (times.isEmpty) return null;
  return (min: times.reduce(math.min), max: times.reduce(math.max));
}

/// The chapter number each point wears: the first event each chapter tells
/// on a track, numbered by the book's reading order.
Map<String, int> chapterMarks(List<List<Placed>> tracks, Map<String, int> chapterNumber) {
  final out = <String, int>{};
  for (final track in tracks) {
    final seen = <String>{};
    for (final p in track) {
      final doc = p.point.documentId;
      if (doc == null || !seen.add(doc)) continue;
      final n = chapterNumber[doc];
      if (n != null) out[p.point.id] = n;
    }
  }
  return out;
}

/// The precision a date is written at: never finer than the point is known,
/// and in years while a year is too short on the board to hold a day.
Precision shownPrecision(Precision known, BoardCamera camera) {
  final visible = _year / camera.mpp >= 250 ? Precision.day : Precision.year;
  return known.index < visible.index ? known : visible;
}

double dotSize(int weight, bool numbered) {
  if (numbered) return 20;
  return weight >= 3
      ? 14
      : weight >= 2
      ? 11
      : 8;
}

/// How tall a tag stands: its date line and up to three lines of title.
double tagHeight(String title, bool prose, double size, {double width = tagWidth}) {
  final charWidth = prose ? size * 0.48 : size * 0.55;
  final perLine = math.max(1, (width / charWidth).floor());
  final lines = math.min(3, math.max(1, (title.length / perLine).ceil()));
  return 14 + lines * size * 1.2 + 6;
}

typedef _OnLane = ({Placed placed, List<int> lanes});

/// What one lane draws in `height` pixels from the camera's top, with tags
/// `tag` pixels wide. `alone` is the phone's way, one timeline on the screen:
/// a point shared from another timeline is labelled here too.
LaneDraw layoutLane({
  required List<Timeline> timelines,
  required List<List<Placed>> tracks,
  required Map<String, int> marks,
  required BoardCamera camera,
  required double height,
  required int lane,
  bool alone = false,
  double tag = tagWidth,
}) {
  final indexOf = {for (var i = 0; i < timelines.length; i++) timelines[i].id: i};
  bool near(double y) => y > -200 && y < height + 200;

  // Every point with the lanes it is drawn on, home first.
  final onLane = [for (final _ in timelines) <_OnLane>[]];
  for (var home = 0; home < tracks.length; home++) {
    for (final p in tracks[home]) {
      final lanes = [home, ...p.point.alsoOn.map((id) => indexOf[id]).whereType<int>()];
      for (final i in lanes) {
        onLane[i].add((placed: p, lanes: lanes));
      }
    }
  }

  return _lane(timelines[lane], lane, onLane[lane], marks, camera, height, near, alone, tag);
}

LaneDraw _lane(
  Timeline timeline,
  int index,
  List<_OnLane> mine,
  Map<String, int> marks,
  BoardCamera camera,
  double height,
  bool Function(double) near,
  bool alone,
  double tag,
) {
  final times = [
    for (final m in mine) ...[m.placed.at, m.placed.point.endAt ?? m.placed.at],
    for (final e in timeline.eras) ...[e.at, e.endAt],
  ];
  final lineY0 = times.isEmpty ? 0.0 : camera.y(times.reduce(math.min)).clamp(-20.0, height + 20);
  final lineY1 = times.isEmpty ? 0.0 : camera.y(times.reduce(math.max)).clamp(-20.0, height + 20);

  final eras = [
    for (final e in timeline.eras)
      if (camera.y(e.endAt) > -10 && camera.y(e.at) < height + 10)
        EraDraw(name: e.name, y0: camera.y(e.at), y1: camera.y(e.endAt)),
  ];

  // Runs of points nearer than groupGap, over the whole lane, so a run's
  // members don't depend on where the screen's edge falls.
  final sorted = [...mine]..sort((a, b) => a.placed.at.compareTo(b.placed.at));
  final runs = <List<_OnLane>>[];
  for (final m in sorted) {
    if (runs.isNotEmpty && (m.placed.at - runs.last.last.placed.at) / camera.mpp < groupGap) {
      runs.last.add(m);
    } else {
      runs.add([m]);
    }
  }
  final grouped = runs
      .where((r) => r.length > 1 && camera.y(r.last.placed.at) > -200 && camera.y(r.first.placed.at) < height + 200)
      .toList();
  final inGroup = {
    for (final r in grouped)
      for (final m in r) m.placed.point.id,
  };

  final groupShapes = [for (final run in grouped) _groupShape(run, marks, camera)];

  final visible = mine.where((m) => near(camera.y(m.placed.at)) && !inGroup.contains(m.placed.point.id)).toList();
  double weightOf(_OnLane m) => marks.containsKey(m.placed.point.id) ? 2.5 : m.placed.point.weight.toDouble();
  visible.sort((a, b) {
    final w = weightOf(b).compareTo(weightOf(a));
    return w != 0 ? w : a.placed.at.compareTo(b.placed.at);
  });

  final shaped = [for (final m in visible) _pointShape(m, index, marks, camera, alone)];

  // A block's header first: it stands for several points.
  final taken = <(double, double)>[];
  bool claim(double y, double h) {
    final a = y - h / 2;
    final b = y + h / 2;
    if (taken.any((t) => !(b + 4 < t.$1 || a - 4 > t.$2))) return false;
    taken.add((a, b));
    return true;
  }

  final groups = [
    for (final g in groupShapes)
      GroupDraw(
        points: g.points,
        times: g.times,
        y0: g.y0,
        y1: g.y1,
        date: g.date,
        hollow: g.hollow,
        labelled: claim((g.y0 + g.y1) / 2, math.max(tagHeight(g.date, true, 16, width: tag), g.y1 - g.y0 + 18)),
      ),
  ];
  final points = [
    for (final s in shaped)
      PointDraw(
        point: s.point,
        y: s.y,
        hollow: s.hollow,
        dot: dotSize(s.point.weight, s.number != null),
        number: s.number,
        title: s.title,
        date: s.date,
        prose: s.prose,
        size: s.size,
        labelled: s.primary && claim(s.y, tagHeight(s.title, s.prose, s.size, width: tag)),
      ),
  ];

  return LaneDraw(
    timeline: timeline,
    index: index,
    lineY0: lineY0,
    lineY1: lineY1,
    eras: eras,
    points: points,
    groups: groups,
    tag: tag,
  );
}

({List<TimelinePoint> points, List<int> times, double y0, double y1, String date, bool hollow}) _groupShape(
  List<_OnLane> run,
  Map<String, int> marks,
  BoardCamera camera,
) {
  final first = run.first.placed;
  final last = run.last.placed;
  final finest = run.map((m) => m.placed.point.precision).reduce((a, b) => a.index > b.index ? a : b);
  final precision = shownPrecision(finest, camera);
  final hollow = run.every((m) => m.placed.hollow);
  final a = first.hollow ? null : formatDate(first.at, precision);
  final b = last.hollow ? null : formatDate(last.at, precision);
  final when = hollow
      ? 'Undated'
      : a != null && b != null && a != b
      ? '$a – $b'
      : (a ?? b)!;
  final chapters = run.map((m) => marks[m.placed.point.id]).whereType<int>().toList();
  final date = chapters.isEmpty
      ? when
      : chapters.length > 1
      ? 'Ch. ${chapters.reduce(math.min)}–${chapters.reduce(math.max)} · $when'
      : 'Ch. ${chapters.first} · $when';
  return (
    points: [for (final m in run) m.placed.point],
    times: [for (final m in run) m.placed.at],
    y0: camera.y(first.at),
    y1: camera.y(last.at),
    date: date,
    hollow: hollow,
  );
}

({
  TimelinePoint point,
  double y,
  bool hollow,
  int? number,
  String title,
  String date,
  bool prose,
  double size,
  bool primary,
})
_pointShape(_OnLane m, int index, Map<String, int> marks, BoardCamera camera, bool alone) {
  final (:point, :at, :hollow) = m.placed;
  final number = marks[point.id];
  final bare = point.documentId != null && point.title.isEmpty;
  final title = bare ? (point.chapter?.title ?? 'Chapter') : point.title;
  final isChapter = number != null;
  final size = isChapter
      ? 15.0
      : point.weight >= 3
      ? 17.0
      : point.weight >= 2
      ? 15.0
      : 13.0;
  final when = hollow ? 'Undated' : formatDate(at, shownPrecision(point.precision, camera));
  return (
    point: point,
    y: camera.y(at),
    hollow: hollow,
    number: number,
    title: title,
    date: isChapter ? 'Ch. $number · $when' : when,
    prose: isChapter || point.weight >= 2,
    size: size,
    // A shared event is labelled once, on the highest lane it is on — or on
    // the one lane shown.
    primary: alone || m.lanes.reduce(math.min) == index,
  );
}

/// The ruler's marks over `height` pixels, no closer than [spacing] apart.
/// Counting in days, the first mark of each month names it, wherever in the
/// month it falls: "15, 29, 12" would never say which month the 12 is in.
List<RulerMark> rulerMarks(BoardCamera camera, double height, {double spacing = 64}) {
  final from = camera.atY(0).floor();
  final to = camera.atY(height).ceil();
  final out = <RulerMark>[];
  int? month;
  for (final t in ticks(from, to, spacing * camera.mpp)) {
    final entered = t.unit == Precision.day && toParts(t.at).month != month;
    month = toParts(t.at).month;
    final label = entered ? formatDayMonth(t.at) : t.label;
    out.add(RulerMark(y: camera.y(t.at), label: label, major: t.unit == Precision.year || label.contains(' ')));
  }
  return out;
}
