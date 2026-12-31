import '../server/dto/projects.dart';
import '../server/dto/snippets.dart';

/// A snippet beside the chapter it was kept from, and that chapter's 1-based
/// place in reading order.
typedef PlacedSnippet = ({Snippet snippet, DocumentSummary chapter, int position});

/// The snippets with their chapters, in the order given. One kept from a page
/// that is not in this draft is left out: there is nowhere to say it is from.
List<PlacedSnippet> placeSnippets(List<Snippet> snippets, List<DocumentSummary> chapters) {
  final positions = {for (var i = 0; i < chapters.length; i++) chapters[i].id: i};
  return [
    for (final snippet in snippets)
      if (positions[snippet.documentId] case final i?) (snippet: snippet, chapter: chapters[i], position: i + 1),
  ];
}
