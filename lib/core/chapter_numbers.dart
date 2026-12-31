import '../server/dto/projects.dart';

/// A chapter row's number and the title shown beside it.
typedef ChapterHead = ({int? number, String title});

final RegExp _ownNumber = RegExp(r'^\s*(?:chapter|chapitre|ch\.)?\s*(\d+)\s*[:.\-–—]?\s*(.*)$', caseSensitive: false);

/// Each chapter's number and shown title, by document id.
///
/// Authors often number their own titles ("Chapter 1: The Bonding
/// Ceremony"), and a counted number beside one would disagree with it as
/// soon as a prologue sits first. So when any title carries a number, the
/// titles are the numbering: that number, the title without it, and no
/// number on the rest (a prologue, a dedication). Otherwise chapters are
/// counted in reading order across folders, and a book element (a
/// dedication, a Part title) takes no number and doesn't move the count.
///
/// A bare "Chapter 12" standing twelfth says nothing the count doesn't: it is
/// the name a new chapter is given, and one of them must not take the numbers
/// off a book of titled chapters.
Map<String, ChapterHead> chapterHeads(List<ChaptersListEntry> tree) {
  final docs = chaptersInTree(tree);
  final authored = _carryNumbers(docs);
  final heads = <String, ChapterHead>{};
  var count = 0;
  for (final doc in docs) {
    if (authored) {
      final match = _ownNumber.firstMatch(doc.label);
      final rest = match?.group(2)?.trim() ?? '';
      heads[doc.id] = match == null
          ? (number: null, title: doc.label)
          : (number: int.parse(match.group(1)!), title: rest.isEmpty ? doc.label : rest);
    } else {
      heads[doc.id] = (number: doc.element == null ? ++count : null, title: doc.label);
    }
  }
  return heads;
}

bool _carryNumbers(List<DocumentSummary> docs) {
  var count = 0;
  for (final doc in docs) {
    if (doc.element == null) count++;
    final match = _ownNumber.firstMatch(doc.label);
    if (match == null) continue;
    final bare = match.group(2)!.trim().isEmpty;
    if (!bare || doc.element != null || int.parse(match.group(1)!) != count) return true;
  }
  return false;
}

final RegExp _defaultName = RegExp(r'^\s*(?:chapter|chapitre|ch\.)[ -]?\d+\s*$', caseSensitive: false);

/// The title is only the name a new chapter is given ("Chapter 12"), which
/// its number already says.
bool isUntitledChapter(String title) => _defaultName.hasMatch(title);
