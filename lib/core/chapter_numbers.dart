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
Map<String, ChapterHead> chapterHeads(List<ChaptersListEntry> tree) {
  final docs = chaptersInTree(tree);
  final authored = docs.any((d) => _ownNumber.hasMatch(d.label));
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

/// How many pages each folder holds, by folder id.
Map<String, int> folderSizes(List<ChaptersListEntry> tree) => {
  for (final entry in tree)
    if (entry is ChapterGroup) entry.id: entry.chapters.length,
};
