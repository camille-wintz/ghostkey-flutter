import 'json.dart';

/// `Draft` (openapi.yaml): one whole manuscript of the book. Exactly one is
/// active, and that one's chapters are what every room reads and writes.
class BookDraft {
  const BookDraft({
    required this.id,
    required this.name,
    required this.isActive,
    required this.chapterCount,
    required this.wordCount,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final bool isActive;
  final int chapterCount;
  final int wordCount;
  final String updatedAt;

  static BookDraft fromJson(Json json) => BookDraft(
    id: asString(json['id']),
    name: asString(json['name']),
    isActive: asBool(json['is_active']),
    chapterCount: asInt(json['chapter_count']),
    wordCount: asInt(json['word_count']),
    updatedAt: asString(json['updated_at']),
  );
}

/// What a new draft starts with.
enum DraftStart {
  /// Every chapter and its text.
  prose,

  /// The same chapters and folders, empty.
  structure,

  /// Nothing.
  blank,
}

/// A draft asked for, and not yet made.
class NewDraft {
  const NewDraft({required this.name, required this.start, required this.fromId});
  final String name;
  final DraftStart start;

  /// The draft it is copied from; not read when [start] is blank.
  final String fromId;

  Json toJson() => {
    'name': name,
    if (start != DraftStart.blank) 'source': {'draft_id': fromId, 'include_prose': start == DraftStart.prose},
  };
}
