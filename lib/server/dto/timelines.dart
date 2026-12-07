import '../../core/story_time.dart';
import 'json.dart';

// Revenant's timelines, as `GET /api/series/{id}/timelines` sends them
// (openapi `Timeline`, `TimelinePoint`, `TimelineEra`). Times are whole
// minutes on the story calendar (core/story_time.dart), never ISO dates.

class Timeline {
  const Timeline({
    required this.id,
    required this.name,
    required this.colour,
    required this.position,
    required this.entityId,
    required this.points,
    required this.eras,
  });

  final String id;
  final String name;
  final String colour;
  final int position;

  /// The world-bible card whose history this is; null for the story.
  final String? entityId;

  /// In track order.
  final List<TimelinePoint> points;

  /// Earliest first.
  final List<TimelineEra> eras;

  factory Timeline.fromJson(Json json) => Timeline(
    id: asString(json['id']),
    name: asString(json['name']),
    colour: asString(json['colour']),
    position: asInt(json['position']),
    entityId: json['entity_id'] as String?,
    points: asJsonList(json['points']).map(TimelinePoint.fromJson).toList(),
    eras: asJsonList(json['eras']).map(TimelineEra.fromJson).toList(),
  );
}

class TimelineEra {
  const TimelineEra({required this.id, required this.name, required this.at, required this.endAt});
  final String id;
  final String name;
  final int at;
  final int endAt;

  factory TimelineEra.fromJson(Json json) => TimelineEra(
    id: asString(json['id']),
    name: asString(json['name']),
    at: asInt(json['at']),
    endAt: asInt(json['end_at']),
  );
}

/// The book and title of the chapter that tells a point.
class PointChapter {
  const PointChapter({required this.projectId, required this.book, required this.seriesIndex, required this.title});
  final String projectId;
  final String book;
  final int seriesIndex;
  final String title;

  factory PointChapter.fromJson(Json json) => PointChapter(
    projectId: asString(json['project_id']),
    book: asString(json['book']),
    seriesIndex: asInt(json['series_index']),
    title: asString(json['title']),
  );
}

class TimelinePoint {
  const TimelinePoint({
    required this.id,
    required this.timelineId,
    required this.seq,
    required this.at,
    required this.endAt,
    required this.precision,
    required this.title,
    required this.notes,
    required this.documentId,
    required this.chapter,
    required this.quote,
    required this.workedOut,
    required this.weight,
    required this.alsoOn,
  });

  final String id;
  final String timelineId;
  final int seq;

  /// Null = undated: known only by its place in track order.
  final int? at;
  final int? endAt;
  final Precision precision;
  final String title;
  final String notes;

  /// The chapter that tells it.
  final String? documentId;
  final PointChapter? chapter;

  /// The line of the book a found point was read from.
  final String? quote;

  /// Why the time is what it is, when it was worked out from the world.
  final String? workedOut;

  /// 1 minor, 2 notable, 3 major.
  final int weight;

  /// The other timelines it is also on; it lives on [timelineId].
  final List<String> alsoOn;

  factory TimelinePoint.fromJson(Json json) => TimelinePoint(
    id: asString(json['id']),
    timelineId: asString(json['timeline_id']),
    seq: asInt(json['seq']),
    at: json['at'] is num ? asInt(json['at']) : null,
    endAt: json['end_at'] is num ? asInt(json['end_at']) : null,
    precision: precisionNamed(asString(json['precision'], 'day')),
    title: asString(json['title']),
    notes: asString(json['notes']),
    documentId: json['document_id'] as String?,
    chapter: json['chapter'] is Map ? PointChapter.fromJson(asJson(json['chapter'])) : null,
    quote: json['quote'] as String?,
    workedOut: json['worked_out'] as String?,
    weight: asInt(json['weight'], 1).clamp(1, 3),
    alsoOn: asStringList(json['also_on']),
  );
}
