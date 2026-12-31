// Which sentence a stretch of text is in. Text and offsets only, so anything
// that holds a paragraph can ask. The desk asks the browser's own segmenter
// (`src/shared/utils/sentences.ts`); Dart has none, so this is that file's
// punctuation rule, which also stops at the full stop Chinese writes with no
// space after it and never before a small letter: `"Go!" he said` is one.

typedef SentenceRange = ({int from, int to});

final RegExp _sentenceEnd = RegExp(
  r'''[.!?…]+[\u00A0\u202F ]?["'»”’)\]]*\s+(?![\s\p{Ll}])|[。！？]+["'”’」』）]*\s*''',
  unicode: true,
);

/// The sentence or sentences of [text] that cover `[from, to)`, without the
/// whitespace around them.
SentenceRange sentenceSpanning(String text, int from, int to) {
  var start = 0;
  var end = text.length;
  for (final match in _sentenceEnd.allMatches(text)) {
    if (match.end <= from) {
      start = match.end;
    } else if (match.end >= to) {
      end = match.end;
      break;
    }
  }
  return trimRange(text, start, end);
}

/// `[from, to)` of [text] without the whitespace at either end.
SentenceRange trimRange(String text, int from, int to) {
  var a = from;
  var b = to;
  while (a < b && isSpace(text, a)) {
    a++;
  }
  while (b > a && isSpace(text, b - 1)) {
    b--;
  }
  return (from: a, to: b);
}

bool isSpace(String text, int i) => text[i].trim().isEmpty;
