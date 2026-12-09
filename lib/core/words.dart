final RegExp _token = RegExp(r'[^\s—]+');

/// The marks a token made only of is not a word. Mirrors the server's
/// `src/lib/text/words.ts` and the desktop's `countWords` — edit them
/// together. French spacing is why: its no-break spaces set « » and ; : ! ?
/// apart, and a plain whitespace split counts each of them as a word.
final Set<int> _punctuation = "!\"#\$%&'()*+,-./:;<=>?@[\\]^_`{|}~«»‹›“”‘’„‚—–…¡¿•·。，、；：？！（）《》〈〉【】「」『』～".runes.toSet();

/// Chinese and Japanese write without spaces: each of their characters is a
/// word of its own (the 字 a Chinese count is in), spaced apart before the
/// split. Mirrors the server's words.ts and its app.count_words (0242).
final RegExp _cjk = RegExp(r'([\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff])');

/// Words in a manuscript string: tokens between whitespace or em dashes
/// holding something other than punctuation — l'homme and dit-il are one word
/// each, stopped—then is two, a lone « or — is none.
int countWords(String? text) {
  if (text == null || text.isEmpty) return 0;
  final spaced = text.replaceAllMapped(_cjk, (m) => ' ${m[1]} ');
  return _token.allMatches(spaced).where((m) => m[0]!.runes.any((r) => !_punctuation.contains(r))).length;
}

/// Space-grouped display form ("12 345"), matching the editor's title block.
String formatWords(int count) {
  final digits = count.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return count < 0 ? '-$buffer' : buffer.toString();
}

/// "1 chapter" / "3 chapters".
String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';
