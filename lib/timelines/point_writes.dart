import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/story_time.dart';
import '../server/dto/json.dart';
import '../server/dto/timelines.dart';
import '../server/providers.dart';
import '../server/timelines/api.dart';
import 'providers.dart';

/// What an author writes on a series' timelines — a new timeline, a new event,
/// the changes to one — each followed by
/// the timelines read again: a new date moves the event, so what the board
/// draws is always what is stored.
class PointWrites {
  PointWrites(this._ref, this.seriesId);
  final Ref _ref;
  final String seriesId;

  Future<Timeline> create(String name) => _then(createTimeline(seriesId, name));

  Future<Timeline> rename(String timelineId, String name) => _then(renameTimeline(seriesId, timelineId, name));

  /// The timeline and its events, for good.
  Future<void> removeTimeline(String timelineId) => _then(deleteTimeline(seriesId, timelineId));

  /// An event at the end of the timeline, undated.
  Future<TimelinePoint> add(String timelineId, String title) => _then(addTimelineEvent(seriesId, timelineId, title));

  Future<TimelinePoint> update(TimelinePoint point, Json patch) => _then(patchTimelinePoint(seriesId, point, patch));

  /// Date it from the author's own words; the server reads them, in any
  /// language, and may pay a model to.
  Future<TimelinePoint> date(TimelinePoint point, String text) async {
    final dated = await _then(dateTimelinePoint(seriesId, point, text));
    _ref.invalidate(quotaProvider);
    return dated;
  }

  /// Move it to another date, its end moving with it, and wait for the
  /// timelines to say so. Answers the change that puts it back.
  Future<Json> move(TimelinePoint point, int at, Precision precision) async {
    final from = point.at, endAt = point.endAt;
    final track = _ref.read(timelinesProvider(seriesId)).value?.where((t) => t.id == point.timelineId).firstOrNull;
    final before = track?.points.takeWhile((p) => p.id != point.id).lastOrNull;
    await update(point, {
      'at': at,
      'precision': precision.name,
      if (from != null && endAt != null) 'end_at': endAt + at - from,
    });
    try {
      await _ref.read(timelinesProvider(seriesId).future);
    } catch (e) {
      // Moved all the same; the room says the timelines did not load.
      debugPrint('[revenant] the timelines were not read again: $e');
    }
    return {
      'at': from,
      'precision': point.precision.name,
      'end_at': endAt,
      // Undated, only its place in the track says where it was.
      if (from == null) 'after_id': before?.id ?? 'start',
    };
  }

  Future<void> remove(TimelinePoint point) => _then(deleteTimelinePoint(seriesId, point));

  Future<T> _then<T>(Future<T> write) async {
    try {
      return await write;
    } finally {
      _ref.invalidate(timelinesProvider(seriesId));
    }
  }
}

final pointWritesProvider = Provider.family<PointWrites, String>(PointWrites.new);
