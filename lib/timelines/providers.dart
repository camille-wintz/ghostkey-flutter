import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../server/dto/timelines.dart';
import '../server/timelines/api.dart';

/// A series' timelines. Keyed by series — the timelines belong to the
/// series, not the book — and dropped when the room is left, so reopening
/// it picks up the desk's edits.
final timelinesProvider = FutureProvider.autoDispose.family<List<Timeline>, String>(
  (ref, seriesId) => listTimelines(seriesId),
);
