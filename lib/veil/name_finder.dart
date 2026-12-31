import '../server/dto/bible.dart';

/// Which card a name in the text opens. The desk's `nameLinks` and
/// `wordFinder`, rule for rule, so a word opens the same card everywhere.
class NameFinder {
  NameFinder(Iterable<BibleEntity> entities) {
    final shown = entities.where((e) => !e.hidden).toList();
    final characters = shown.where((e) => e.type == BibleEntityType.character).toList();
    final world = shown.where((e) => e.type != BibleEntityType.character).toList();
    // A place or a term is called by its card's name however that is written;
    // every other form has to be a proper name. Characters come before the
    // rest, and names before aliases: the first to claim a word has it.
    for (final e in characters) {
      if (_proper.hasMatch(e.name.trim())) _claim(e, e.name);
    }
    for (final e in world) {
      _claim(e, e.name);
    }
    for (final e in [...characters, ...world]) {
      e.aliases.where((a) => _proper.hasMatch(a.trim())).forEach((a) => _claim(e, a));
    }
    if (_byWord.isEmpty) return;
    // Longest first, so "Anne Marsh" is one name and not "Anne" and a stray.
    final words = _byWord.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    final any = words.map((w) => RegExp.escape(w).replaceAll("'", "['‘’ʼ]")).join('|');
    _pattern = RegExp('(?<![\\p{L}\\p{N}])(?:$any)(?![\\p{L}\\p{N}])', unicode: true);
  }

  static final _proper = RegExp(r'^\p{Lu}', unicode: true);
  static final _apostrophes = RegExp('[‘’ʼ]');

  /// Far more than a name, far less than a chapter kept as one paragraph.
  static const _reach = 200;

  final Map<String, BibleEntity> _byWord = {};
  RegExp? _pattern;

  /// A form is looked for as it is written, capital and all: a Will is not
  /// every "will". One that opens small is also found opening a sentence.
  void _claim(BibleEntity entity, String form) {
    final word = form.trim().replaceAll(_apostrophes, "'");
    if (word.length < 2) return;
    _byWord.putIfAbsent(word, () => entity);
    _byWord.putIfAbsent(word[0].toUpperCase() + word.substring(1), () => entity);
  }

  /// The card named where the caret or the selection [from]..[to] stands. A
  /// selection may run a possessive past the name ("Odile's"); one that takes
  /// in more is about the passage, not the name.
  BibleEntity? at(String text, int from, int to) {
    final pattern = _pattern;
    if (pattern == null || from < 0 || to > text.length || to - from > _reach) return null;
    final start = from > _reach ? from - _reach : 0;
    final end = to + _reach < text.length ? to + _reach : text.length;
    for (final match in pattern.allMatches(text.substring(start, end))) {
      if (start + match.start > from) return null;
      final stop = start + match.end;
      if (from <= stop && to <= stop + (from == to ? 0 : 2)) {
        return _byWord[match[0]!.replaceAll(_apostrophes, "'")];
      }
    }
    return null;
  }
}
