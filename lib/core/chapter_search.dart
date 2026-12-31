import '../server/dto/projects.dart';

/// One row of the chapter list as it is drawn: a folder heading, or a chapter
/// that may sit inside one.
sealed class ChapterListRow {
  const ChapterListRow();
}

class FolderRow extends ChapterListRow {
  const FolderRow({required this.id, required this.name});

  /// The folder's id — what collapse state and list keys go by.
  final String id;
  final String name;
}

class ChapterRow extends ChapterListRow {
  const ChapterRow(this.doc, {required this.nested});
  final DocumentSummary doc;
  final bool nested;

  ChapterRow withNested(bool value) => ChapterRow(doc, nested: value);
}

/// The foot of an open folder, where a chapter is added to it. A chapter
/// dropped above it is the folder's last; below it, out of the folder.
class FolderEndRow extends ChapterListRow {
  const FolderEndRow({required this.id, required this.name});
  final String id;
  final String name;
}

/// The chapter tree flattened for drawing: folders in place, their chapters
/// nested under them and a [FolderEndRow] closing each; collapsed ones
/// contributing only their heading.
///
/// Narrowed — by [query], or by [only] — it keeps what matches, still under
/// its folder's heading. Every folder is then open, one with nothing to show
/// is gone, and none has a foot: no chapter is added to a partial list.
List<ChapterListRow> filterChapterTree(
  List<ChaptersListEntry> tree,
  String query,
  bool Function(String folderId) isCollapsed, {
  bool Function(DocumentSummary doc)? only,
}) {
  final narrowed = only != null || fold(query).isNotEmpty;
  bool fits(DocumentSummary doc) => matchesQuery(doc.label, query) && (only?.call(doc) ?? true);
  final rows = <ChapterListRow>[];
  for (final entry in tree) {
    switch (entry) {
      case DocumentSummary():
        if (fits(entry)) rows.add(ChapterRow(entry, nested: false));
      case ChapterGroup(:final id, :final name):
        final shown = entry.chapters.where(fits);
        if (narrowed && shown.isEmpty) continue;
        rows.add(FolderRow(id: id, name: name));
        if (!narrowed && isCollapsed(id)) continue;
        rows.addAll(shown.map((doc) => ChapterRow(doc, nested: true)));
        if (!narrowed) rows.add(FolderEndRow(id: id, name: name));
    }
  }
  return rows;
}

/// Does a title match what was typed? The one place that decides, so the
/// chapter list and the note list can never disagree about it. Case- and
/// accent-insensitive: an author searching a French manuscript should not have
/// to reproduce the diacritics to find their own chapter.
bool matchesQuery(String title, String query) {
  final needle = fold(query);
  return needle.isEmpty || fold(title).contains(needle);
}

/// Lowercased and stripped of diacritics. Dart has no Unicode normalisation in
/// the core library, so the accents are folded by table: Latin-1 and Latin
/// Extended-A, which is every letter the languages this app is written in
/// use. A character outside the table folds to itself.
String fold(String value) {
  final lower = value.trim().toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    out.write(_folds[ch] ?? ch);
  }
  return out.toString();
}

const Map<String, String> _folds = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ă': 'a',
  'ą': 'a',
  'æ': 'ae',
  'ç': 'c',
  'ć': 'c',
  'ĉ': 'c',
  'ċ': 'c',
  'č': 'c',
  'ď': 'd',
  'đ': 'd',
  'ð': 'd',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ĕ': 'e',
  'ė': 'e',
  'ę': 'e',
  'ě': 'e',
  'ĝ': 'g',
  'ğ': 'g',
  'ġ': 'g',
  'ģ': 'g',
  'ĥ': 'h',
  'ħ': 'h',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ĩ': 'i',
  'ī': 'i',
  'ĭ': 'i',
  'į': 'i',
  'ı': 'i',
  'ĵ': 'j',
  'ķ': 'k',
  'ĺ': 'l',
  'ļ': 'l',
  'ľ': 'l',
  'ŀ': 'l',
  'ł': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ņ': 'n',
  'ň': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ŏ': 'o',
  'ő': 'o',
  'œ': 'oe',
  'ŕ': 'r',
  'ŗ': 'r',
  'ř': 'r',
  'ś': 's',
  'ŝ': 's',
  'ş': 's',
  'š': 's',
  'ß': 'ss',
  'ţ': 't',
  'ť': 't',
  'ŧ': 't',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ũ': 'u',
  'ū': 'u',
  'ŭ': 'u',
  'ů': 'u',
  'ű': 'u',
  'ų': 'u',
  'ŵ': 'w',
  'ý': 'y',
  'ÿ': 'y',
  'ŷ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
  'þ': 'th',
};
