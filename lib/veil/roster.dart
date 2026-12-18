import '../core/chapter_search.dart';
import '../server/dto/bible.dart';

// The roster as it is drawn, derived from the bible: pure, so the grouping,
// the sorting and the search can be tested without a device. Ported from
// the desktop's `useBibleFilters` / `useBibleOverview` / `types/bible.ts`;
// display helpers only, no author-layer folding (that is the server's job).

/// The roster's shelves: one tab each. The world's kinds share one, so a
/// phone's tab bar stays four wide.
const List<List<BibleEntityType>> rosterShelves = [
  [BibleEntityType.character],
  [BibleEntityType.place],
  [BibleEntityType.magic, BibleEntityType.creature, BibleEntityType.organization, BibleEntityType.term],
];

/// The shelf (tab index) a kind of card sits on.
int shelfFor(BibleEntityType type) {
  final i = rosterShelves.indexWhere((shelf) => shelf.contains(type));
  return i < 0 ? rosterShelves.length - 1 : i;
}

final List<BibleEntityType> _typeOrder = [for (final shelf in rosterShelves) ...shelf];

/// One book of the series as a tab.
class BookTab {
  const BookTab({required this.id, required this.label});
  final String id;
  final String label;
}

/// One type's block of the roster, sorted by presence.
class RosterGroup {
  const RosterGroup({required this.type, required this.entities});
  final BibleEntityType type;
  final List<BibleEntity> entities;
}

/// The roster under a search, a type tab and a book tab.
class RosterView {
  const RosterView({
    required this.groups,
    required this.shown,
    required this.total,
    required this.hidden,
    required this.peak,
  });

  /// Matching entities grouped by type, in shelf order.
  final List<RosterGroup> groups;
  final int shown;

  /// Visible entities before the search and the type tab — the "of N" the
  /// footer counts against, so filtering never looks like the bible shrank.
  final int total;
  final List<BibleEntity> hidden;

  /// The busiest entity under the current book: the scale every presence bar
  /// is drawn against. Never zero — it divides.
  final int peak;
}

/// Every book of the series, in reading order — empty for a standalone, the
/// tabs being worth their row only when there is something to switch between.
List<BookTab> bookTabs(List<BibleEntity> entities) {
  final seen = <String, String>{};
  for (final entity in entities) {
    for (final book in entity.books) {
      seen.putIfAbsent(book.projectId, () => book.title);
    }
  }
  if (seen.length < 2) return const [];
  return [for (final entry in seen.entries) BookTab(id: entry.key, label: entry.value)];
}

/// Does the entity answer to what was typed? Name, extracted name and every
/// alias, accent- and case-blind.
bool matchesEntity(BibleEntity entity, String query) {
  final needle = fold(query);
  if (needle.isEmpty) return true;
  return [entity.name, entity.extractedName, ...entity.aliases].any((form) => fold(form).contains(needle));
}

/// The roster filtered and grouped. `book` null is the "All" tab. Author-added
/// entities pass every book filter: they have no mentions anywhere until the
/// author writes them in, and filtering them out would read as the save
/// having failed.
RosterView buildRoster(List<BibleEntity> entities, {String query = '', List<BibleEntityType>? types, String? book}) {
  final visible = entities.where((e) => !e.hidden).toList();
  final hidden = entities.where((e) => e.hidden).toList();

  final inBook = visible.where((e) => book == null || e.isUser || e.mentionsIn(book) > 0).toList();
  final matched = inBook.where((e) => matchesEntity(e, query) && (types == null || types.contains(e.type))).toList();

  int presence(BibleEntity e) => e.mentionsIn(book);
  final groups = [
    for (final t in _typeOrder)
      RosterGroup(
        type: t,
        entities: matched.where((e) => e.type == t).toList()
          ..sort((a, b) {
            final byPresence = presence(b).compareTo(presence(a));
            // Folded, not lowercased: a code-point compare files Élodie
            // after Zed, which no author would call alphabetical.
            return byPresence != 0 ? byPresence : fold(a.name).compareTo(fold(b.name));
          }),
      ),
  ].where((g) => g.entities.isNotEmpty).toList();

  // Scaled against the book in view, not the whole series: a book-two cast
  // measured against a book-one protagonist would read as uniformly absent.
  var peak = 1;
  for (final e in inBook) {
    if (presence(e) > peak) peak = presence(e);
  }

  return RosterView(groups: groups, shown: matched.length, total: inBook.length, hidden: hidden, peak: peak);
}

/// An entity this book never mentions but a sibling does — drawn as the word
/// "series" rather than a bare 0 the author would take for a bug.
bool appearsElsewhere(BibleEntity entity, String projectId) =>
    entity.mentionCount == 0 && entity.books.any((b) => b.projectId != projectId && b.mentionCount > 0);

/// The presence bar's fill, 0–1. Floors at a sliver so a one-chapter walk-on
/// still reads as present rather than as missing data.
double presenceFraction(int count, int peak) {
  if (count <= 0) return 0;
  final fraction = count / (peak < 1 ? 1 : peak);
  return fraction < 0.06 ? 0.06 : (fraction > 1 ? 1 : fraction);
}

/// The bible in four numbers: entities, characters, dossiers written,
/// portraits — the one part of the desktop landing page that fits a phone.
class BibleStats {
  const BibleStats({required this.entities, required this.characters, required this.dossiers, required this.portraits});
  final int entities;
  final int characters;
  final int dossiers;
  final int portraits;

  String get line => [
    _count(entities, 'entity', 'entities'),
    _count(characters, 'character', 'characters'),
    _count(dossiers, 'dossier', 'dossiers'),
    _count(portraits, 'portrait', 'portraits'),
  ].join(' · ');
}

BibleStats bibleStats(List<BibleEntity> entities, Map<String, Dossier> dossiers) {
  final visible = entities.where((e) => !e.hidden);
  return BibleStats(
    entities: visible.length,
    characters: visible.where((e) => e.type == BibleEntityType.character).length,
    dossiers: visible.where((e) => dossiers.containsKey(e.key)).length,
    portraits: visible.where((e) => e.imageAssetId != null).length,
  );
}

String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

/// "3 chapters" / "1 chapter".
String chapterCount(int n) => _count(n, 'chapter', 'chapters');

/// Joining words a name keeps small unless one opens it.
const smallWords = {
  'a', 'an', 'and', 'at', 'by', 'for', 'in', 'of', 'on', 'or', 'the', 'to', 'upon', //
  'de', 'del', 'della', 'der', 'des', 'di', 'du', 'en', 'et', 'la', 'le', 'les', 'sur', 'van', 'von', 'y',
};

final _word = RegExp(r'[^\s-]+', unicode: true);
final _capital = RegExp(r'\p{Lu}', unicode: true);
final _elision = RegExp(r"^[dl]['’]\p{L}", unicode: true);
final _opening = RegExp(r'^([^\p{L}\p{N}]*)(\p{L})', unicode: true);

/// A name as Veil shows it: every word opens with a capital ("jean-luc
/// McKay" → "Jean-Luc McKay"), joining words aside. Letters are only ever
/// raised, so a capital the author typed stays ("d'Arcy"). Display only: the
/// stored name is never changed. The desk's `titleCase`.
String titleCase(String name) {
  var first = true;
  return name.replaceAllMapped(_word, (m) {
    final word = m[0]!;
    final opens = first;
    first = false;
    if (!opens && (smallWords.contains(word) || _capital.hasMatch(word))) return word;
    if (!opens && _elision.hasMatch(word)) return word.substring(0, 2) + word[2].toUpperCase() + word.substring(3);
    return word.replaceFirstMapped(_opening, (o) => '${o[1]}${o[2]!.toUpperCase()}');
  });
}

/// The dossier's one-line answer to "who is this": the opening sentence of
/// the card's dossier text ([BibleEntity.notes]), markdown stripped. The
/// 30-character floor before the terminator stops "Dr. Kellas is…" cutting
/// the line to two words; when nothing matches the whole text stands in and
/// the caller's truncation handles it. No dossier text, no summary — the
/// surfaces show nothing rather than invent one.
String dossierSummary(String notes) {
  final plain = stripMarkdown(notes);
  if (plain.isEmpty) return '';
  final match = RegExp(r'^.{30,}?[.!?](?=\s|$)').firstMatch(plain);
  return (match?.group(0) ?? plain).trim();
}

/// Markdown as one line of plain text: heading lines dropped (a section's
/// title is not its content), list and quote markers, emphasis marks and
/// link targets removed, whitespace collapsed.
String stripMarkdown(String markdown) {
  final lines = markdown
      .split('\n')
      .where((l) => !RegExp(r'^\s{0,3}#{1,6}(\s|$)').hasMatch(l))
      .map((l) => l.replaceFirst(RegExp(r'^\s*(>\s*)*([-*+]|\d+[.)])\s+'), '').replaceFirst(RegExp(r'^\s*>\s*'), ''));
  return lines
      .join(' ')
      .replaceAllMapped(RegExp(r'\[([^\]]*)\]\([^)]*\)'), (m) => m[1]!)
      .replaceAll(RegExp(r'\*+|_+|`'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// The card that already answers to [name], by its name or an alias — asked
/// while the author types, so the add sheet can say so before they press
/// Add. The server decides for real (a name it knows comes back as that
/// card); this is the same fold the search uses, which is close enough to
/// warn.
BibleEntity? entityAnsweringTo(List<BibleEntity> entities, String name) {
  final needle = _nameKey(name);
  if (needle.isEmpty) return null;
  return entities.where((e) => _nameKey(e.name) == needle || e.aliases.any((a) => _nameKey(a) == needle)).firstOrNull;
}

String _nameKey(String name) => fold(name).replaceAll(RegExp(r'\s+'), ' ');

/// A chapter filename as a title: the `.md` dropped.
String chapterLabel(String filename) => filename.replaceAll(RegExp(r'\.md$', caseSensitive: false), '');
