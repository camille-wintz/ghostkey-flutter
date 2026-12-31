// Where a line-edit note's quote sits in the text, for REPLACING it — the
// desk's `findUniqueQuoteRange` (ghost-key/src/shared/utils/locateQuote.ts)
// and `resolveSuggestion`. Quotes are model output: usually verbatim, but
// typography drifts (curly vs straight quotes, guillemets, dashes, the
// no-break spaces French puts inside « »). So the match is exact, then
// typography-folded, and only ever unique: a quote that appears twice gives
// no evidence which one the note meant, and applying to the first is a coin
// flip on the author's prose. The fold is the typography's
// (typography/fold.dart), the one the desk and the server match through too.
// No prefix tier either — a prefix covers four
// words of a fifteen-word quote, and replacing it would splice the
// suggestion mid-sentence.

import 'typography/fold.dart';

typedef QuoteRange = ({int from, int to});

/// 0, 1 or 2 — the callers only ask "exactly one?".
int _countUpToTwo(String haystack, String needle) {
  final first = haystack.indexOf(needle);
  if (first == -1) return 0;
  return haystack.indexOf(needle, first + (needle.isEmpty ? 1 : needle.length)) == -1 ? 1 : 2;
}

/// The unique range of `quote` in `doc`, or null — which is the normal answer
/// for a badly-behaved quote, not an error.
QuoteRange? findUniqueQuoteRange(String doc, String quote) {
  final trimmed = quote.trim();
  if (trimmed.isEmpty) return null;

  if (_countUpToTwo(doc, trimmed) == 1) {
    final at = doc.indexOf(trimmed);
    return (from: at, to: at + trimmed.length);
  }
  final foldedDoc = fold(doc);
  final foldedQuote = fold(trimmed).text.trim();
  if (foldedQuote.isEmpty) return null;
  if (_countUpToTwo(foldedDoc.text, foldedQuote) != 1) return null;
  final at = foldedDoc.text.indexOf(foldedQuote);
  // One past the last matched unit, not the start of the next surviving one:
  // a space the fold dropped after the match (after a closing », before a
  // French !) stays outside the range instead of being replaced away.
  return (from: foldedDoc.map[at], to: foldedDoc.map[at + foldedQuote.length - 1] + 1);
}

/// How many leading words of a quote the last tier of [findQuoteRange] looks for.
const int _prefixWords = 4;

/// Where to SCROLL for `quote` — the desk's `findQuoteRange`. Best effort,
/// since a wrong guess costs a jump and not a sentence: the first copy when it
/// repeats, and its opening words when the tail has drifted. Never for
/// replacing text.
QuoteRange? findQuoteRange(String doc, String quote) {
  final trimmed = quote.trim();
  if (trimmed.isEmpty) return null;
  final exact = doc.indexOf(trimmed);
  if (exact != -1) return (from: exact, to: exact + trimmed.length);

  final foldedDoc = fold(doc);
  final foldedQuote = fold(trimmed).text.trim();
  if (foldedQuote.isEmpty) return null;
  QuoteRange? find(String needle) {
    final at = foldedDoc.text.indexOf(needle);
    return at == -1 ? null : (from: foldedDoc.map[at], to: foldedDoc.map[at + needle.length - 1] + 1);
  }

  final whole = find(foldedQuote);
  if (whole != null) return whole;
  final words = foldedQuote.split(RegExp(r'\s+'));
  return words.length <= _prefixWords ? null : find(words.take(_prefixWords).join(' '));
}

/// Why a note has no Accept.
enum Unappliable {
  /// The model saw a problem and offered no wording, or offered what is
  /// already there.
  noSuggestion,

  /// The quote is gone from the text, or appears more than once.
  notFound,
}

sealed class ResolvedNote {
  const ResolvedNote();
}

class Applicable extends ResolvedNote {
  const Applicable(this.range, this.proposed);
  final QuoteRange range;
  final String proposed;
}

class NotApplicable extends ResolvedNote {
  const NotApplicable(this.reason);
  final Unappliable reason;
}

/// Resolve one note's quote and suggestion against `doc` as it stands now.
ResolvedNote resolveNote(String doc, String quote, String? suggestion) {
  final proposed = suggestion?.trim() ?? '';
  if (proposed.isEmpty) return const NotApplicable(Unappliable.noSuggestion);
  final range = findUniqueQuoteRange(doc, quote);
  if (range == null) return const NotApplicable(Unappliable.notFound);
  // The model quoting its own proposal back is not a fix, and applying it
  // would bump the version for nothing.
  if (doc.substring(range.from, range.to) == proposed) return const NotApplicable(Unappliable.noSuggestion);
  return Applicable(range, proposed);
}
