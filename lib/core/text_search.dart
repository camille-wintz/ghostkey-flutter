// Plain-text search over one document — the phone's half of the desk's
// `core/search/textSearch.ts`, without its regex and whole-word switches: a
// phone keyboard is no place to type a pattern. Case-insensitive, literal.

typedef TextMatch = ({int offset, String before, String match, String after});

/// Characters of context each side of a match.
const int snippetContext = 60;

/// Every match of [query] in [text], in order, up to [limit]. The count of all
/// matches is [total], which can exceed what is returned.
({List<TextMatch> matches, int total}) findMatches(String text, String query, {int limit = 20}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return (matches: const [], total: 0);
  final hay = text.toLowerCase();
  final matches = <TextMatch>[];
  var total = 0;
  var at = hay.indexOf(needle);
  while (at >= 0) {
    total++;
    if (matches.length < limit) matches.add(_snippet(text, at, needle.length));
    at = hay.indexOf(needle, at + needle.length);
  }
  return (matches: matches, total: total);
}

TextMatch _snippet(String text, int at, int length) {
  final end = at + length;
  final from = _wordStart(text, (at - snippetContext).clamp(0, at));
  final to = _wordEnd(text, (end + snippetContext).clamp(end, text.length));
  String flat(String s) => s.replaceAll(RegExp(r'\s+'), ' ');
  return (
    offset: at,
    before: '${from > 0 ? '…' : ''}${flat(text.substring(from, at)).trimLeft()}',
    match: text.substring(at, end),
    after: '${flat(text.substring(end, to)).trimRight()}${to < text.length ? '…' : ''}',
  );
}

/// Snippets break on a space rather than mid-word.
int _wordStart(String text, int i) {
  final space = text.lastIndexOf(' ', i);
  return i == 0 || space < 0 ? i : (i - space < 16 ? space + 1 : i);
}

int _wordEnd(String text, int i) {
  final space = text.indexOf(' ', i);
  return i >= text.length || space < 0 ? i : (space - i < 16 ? space : i);
}

/// A place in a document a search pointed at: the words it found, and where
/// they were when it looked ([offset], null for a passage the server's index
/// gave back). Both from a read that can be behind the chapter by the time
/// it opens.
typedef PassageTarget = ({String quote, int? offset});

/// Where [target] is in [text] now, or null when it is gone. The offset wins
/// while the same words still sit there; otherwise the nearest copy of the
/// words to it, then — for a passage the author has since touched — its
/// opening words alone.
({int from, int to})? locatePassage(String text, PassageTarget target) {
  final quote = target.quote.trim();
  if (quote.isEmpty) return null;
  final hay = text.toLowerCase();
  final needle = quote.toLowerCase();
  final at = target.offset;
  if (at != null && at >= 0 && at + needle.length <= hay.length && hay.startsWith(needle, at)) {
    return (from: at, to: at + quote.length);
  }
  final found = _nearest(hay, needle, at ?? 0);
  if (found != null) return (from: found, to: found + quote.length);
  final lead = needle.split(RegExp(r'\s+')).take(8).join(' ');
  if (lead.length >= 12 && lead != needle) {
    final from = _nearest(hay, lead, at ?? 0);
    if (from != null) return (from: from, to: from + lead.length);
  }
  return null;
}

int? _nearest(String hay, String needle, int near) {
  int? best;
  var i = hay.indexOf(needle);
  while (i >= 0) {
    if (best == null || (i - near).abs() < (best - near).abs()) best = i;
    i = hay.indexOf(needle, i + 1);
  }
  return best;
}
