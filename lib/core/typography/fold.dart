// The comparison fold: text with its typography taken out, so a model's
// `"Viens!"` and the page's `« Viens ! »` are equal — with a map back to
// where each surviving unit came from. Style-blind on purpose: it knows every
// style's marks because it reads them off the table. A port of the server's
// `lib/typography/fold.ts`.

import 'styles.g.dart';

/// `map[i]` is the index in the original of folded unit `i`; `map[length]` is
/// the original length, so a range end maps too.
typedef Folded = ({String text, List<int> map});

/// Every style's quotation marks fold to their ASCII stand-ins, dashes to a
/// hyphen, and every space variant to a plain space. One UTF-16 unit in, one
/// out.
final Map<String, String> _glyphs = () {
  final glyphs = <String, String>{
      '\u00A0': ' ',
    '\u202F': ' ',
    '\n': ' ',
    '\r': ' ',
    '\t': ' ',
  };
  for (final style in styleRows.values) {
    for (final ch in (style.open + style.close + style.openers + style.closers).split('')) {
      glyphs[ch] = '"';
    }
    for (final ch in (style.singleOpen + style.singleClose + style.singleOpeners + style.singleClosers).split('')) {
      glyphs[ch] = "'";
    }
    glyphs[style.dash] = '-';
  }
  return glyphs;
}();

/// Marks some style puts a no-break space before.
final Set<String> _spacedMarks = {for (final style in styleRows.values) ...style.spaceBefore.keys};

/// A run of spaces collapses to one and a space next to a quotation mark, or
/// before a spaced mark, is dropped. Nothing else moves, so a folded index
/// maps straight back onto the original.
Folded fold(String s) {
  var last = '';
  final chars = <String>[];
  final map = <int>[];
  for (var i = 0; i < s.length; i++) {
    final ch = _glyphs[s[i]] ?? s[i].toLowerCase();
    if (ch == ' ') {
      if (last == ' ' || last == '"' || last == "'") continue;
    } else if (ch == '"' || ch == "'" || _spacedMarks.contains(ch)) {
      if (last == ' ') {
        chars.removeLast();
        map.removeLast();
      }
    }
    chars.add(ch);
    map.add(i);
    last = ch;
  }
  map.add(s.length);
  return (text: chars.join(), map: map);
}
