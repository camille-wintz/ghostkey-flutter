import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/maps.dart';
import 'maps.dart';
import 'whereabouts.dart';

/// The chapter — or the run of chapters — the author is looking at on a map.
class WhoIsWhereState {
  const WhoIsWhereState({this.chapter = 0, this.until, this.range = false, this.follow});

  /// The chapter shown, or the range's first, as an index into the book's.
  final int chapter;

  /// The range's other end; null until a range is opened.
  final int? until;
  final bool range;

  /// Whose way a range shows; null until one is picked, and then the one who
  /// moves most (`followedIn`).
  final String? follow;
}

class WhoIsWhere extends Notifier<WhoIsWhereState> {
  WhoIsWhere(this.key);
  final MapKey key;

  @override
  WhoIsWhereState build() => const WhoIsWhereState();

  void show(int chapter) =>
      state = WhoIsWhereState(chapter: chapter, until: state.until, range: state.range, follow: state.follow);

  void showUntil(int until) =>
      state = WhoIsWhereState(chapter: state.chapter, until: until, range: state.range, follow: state.follow);

  /// One chapter, or a range — which opens from the chapter in view to the
  /// book's last, for the author to narrow.
  void setRange(bool range, int chapterCount) => state = WhoIsWhereState(
    chapter: state.chapter,
    until: range ? (state.until ?? chapterCount - 1) : state.until,
    range: range,
    follow: state.follow,
  );

  /// Follow one person, over a range: from one chapter it opens to the last.
  void follow(String name, int chapterCount) => state = WhoIsWhereState(
    chapter: state.chapter,
    until: state.until ?? chapterCount - 1,
    range: true,
    follow: name,
  );
}

final whoIsWhereProvider = NotifierProvider.autoDispose.family<WhoIsWhere, WhoIsWhereState, MapKey>(WhoIsWhere.new);

/// The span in reading order: the first and last chapter shown.
({int first, int last}) spanOf(WhoIsWhereState s, int count) {
  if (count == 0) return (first: 0, last: 0);
  final chapter = s.chapter.clamp(0, count - 1);
  if (!s.range || s.until == null) return (first: chapter, last: chapter);
  final until = s.until!.clamp(0, count - 1);
  return (first: chapter < until ? chapter : until, last: chapter < until ? until : chapter);
}

/// Where the chapters in view leave everyone on [drawing]; null before the
/// book has an index, or for a chapter that hasn't been read.
ChapterPositions? positionsFor(MapDrawing drawing, PlaceIndex index, WhoIsWhereState s) {
  final chapters = index.chapters;
  if (chapters.isEmpty) return null;
  final span = spanOf(s, chapters.length);
  if (span.last > span.first) {
    return positionsAcross(drawing, [
      for (final c in chapters.sublist(span.first, span.last + 1)) c.people,
    ], index.withinOf);
  }
  final people = chapters[span.first].people;
  return people == null ? null : positionsOn(drawing, people, index.withinOf);
}

/// Everyone a range puts on the map, the ones who move most first.
List<String> peopleAcross(ChapterPositions positions) {
  final movers = [...positions.trails]..sort((a, b) => b.places.length.compareTo(a.places.length));
  final names = [for (final t in movers) t.name];
  return [
    ...names,
    for (final g in positions.placed)
      for (final n in g.names)
        if (!names.contains(n)) n,
  ];
}

/// Whose way the range shows: the one picked while they are in it, else the
/// one who moves most.
String? followedIn(ChapterPositions positions, WhoIsWhereState s) {
  final people = peopleAcross(positions);
  return people.contains(s.follow) ? s.follow : people.firstOrNull;
}
