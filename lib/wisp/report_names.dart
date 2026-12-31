import '../core/chapter_title.dart';
import '../server/dto/projects.dart';
import 'access.dart';

/// What a note or a file made of a critique is called: "Developmental edit",
/// or "Chapter critique — Chapter 4, The Long Road North". [chapters] are the
/// book's own, in order (`critiqueChapters`).
String critiqueName(String analysis, List<DocumentSummary> chapters, String? chapterId) {
  if (analysis == devEditAnalysis) return 'Developmental edit';
  final at = chapters.indexWhere((c) => c.id == chapterId);
  if (at < 0) return 'Chapter critique';
  final t = chapterTitle(chapters[at].filename, at);
  return 'Chapter critique — ${t.title == null ? t.label : '${t.label}, ${t.title}'}';
}
