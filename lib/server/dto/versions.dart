import 'json.dart';

// The three kinds of thing an author can bring back, as openapi.yaml has them.

/// `ChapterVersion`: one saved revision of a chapter, with its text.
class ChapterVersion {
  const ChapterVersion({
    required this.id,
    required this.documentId,
    required this.content,
    required this.wordCount,
    required this.createdAt,
  });

  final String id;
  final String documentId;
  final String content;
  final int wordCount;
  final String createdAt;

  static ChapterVersion fromJson(Json json) => ChapterVersion(
    id: asString(json['id']),
    documentId: asString(json['document_id']),
    content: asString(json['content']),
    wordCount: asInt(json['word_count']),
    createdAt: asString(json['created_at']),
  );
}

/// `ProjectVersion`: the whole draft, tagged by the author at one moment.
class ProjectVersion {
  const ProjectVersion({
    required this.id,
    required this.name,
    required this.sourceDraftName,
    required this.chapterCount,
    required this.wordCount,
    required this.createdAt,
  });

  final String id;
  final String name;

  /// The tagged draft's name, frozen at tag time.
  final String? sourceDraftName;
  final int chapterCount;
  final int wordCount;
  final String createdAt;

  static ProjectVersion fromJson(Json json) => ProjectVersion(
    id: asString(json['id']),
    name: asString(json['name']),
    sourceDraftName: json['source_draft_name'] as String?,
    chapterCount: asInt(json['chapter_count']),
    wordCount: asInt(json['word_count']),
    createdAt: asString(json['created_at']),
  );
}

/// `ProjectVersionChapter`: one chapter as a tagged version holds it.
class ProjectVersionChapter {
  const ProjectVersionChapter({
    required this.id,
    required this.filename,
    required this.folder,
    required this.wordCount,
    required this.content,
  });

  final String id;
  final String filename;

  /// The name of the folder it was in when tagged.
  final String? folder;
  final int wordCount;
  final String content;

  static ProjectVersionChapter fromJson(Json json) => ProjectVersionChapter(
    id: asString(json['id']),
    filename: asString(json['filename']),
    folder: json['folder'] as String?,
    wordCount: asInt(json['word_count']),
    content: asString(json['content']),
  );
}

/// `DeletedChapter`: a chapter in the book's trash, and the draft it goes
/// back to.
class DeletedChapter {
  const DeletedChapter({
    required this.id,
    required this.filename,
    required this.wordCount,
    required this.draftName,
    required this.draftIsActive,
    required this.deletedAt,
  });

  final String id;
  final String filename;
  final int wordCount;
  final String draftName;
  final bool draftIsActive;
  final String deletedAt;

  static DeletedChapter fromJson(Json json) => DeletedChapter(
    id: asString(json['id']),
    filename: asString(json['filename']),
    wordCount: asInt(json['word_count']),
    draftName: asString(json['draft_name']),
    draftIsActive: asBool(json['draft_is_active'], true),
    deletedAt: asString(json['deleted_at']),
  );
}
