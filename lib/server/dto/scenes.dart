import 'json.dart';

/// `Scene` in openapi.yaml: a range of a chapter's text with a name. The
/// boundary between two scenes is nothing in the prose, and the ranges cover
/// the chapter with no gap. The summary is the chat's to read, so it is not
/// kept here.
class Scene {
  const Scene({
    required this.id,
    required this.documentId,
    required this.position,
    required this.start,
    required this.end,
    required this.title,
  });

  final String id;
  final String documentId;

  /// 0-based place in the chapter.
  final int position;

  /// Offsets into the chapter's content, [end] exclusive.
  final int start;
  final int end;
  final String title;

  String get label => title.isEmpty ? 'Scene ${position + 1}' : title;

  static Scene fromJson(Json json) => Scene(
    id: asString(json['id']),
    documentId: asString(json['document_id']),
    position: asInt(json['position']),
    start: asInt(json['start']),
    end: asInt(json['end']),
    title: asString(json['title']),
  );
}
