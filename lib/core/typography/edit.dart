// Typography at type time: what one edit to the editor's text should become,
// given what already sits before it. A port of the server's
// `lib/typography/edit.ts`; reads the style's row, never its name.

import 'engine.dart';
import 'styles.dart';

/// The text after a substitution, and where the caret lands.
class SmartEdit {
  const SmartEdit(this.text, this.cursor);
  final String text;
  final int cursor;
}

/// The characters whose arrival can change the text under this style — what
/// is checked before paying for a parity scan of the document.
String _triggersOf(QuoteStyle style) {
  final own = style.setsOwnMarks ? style.open + style.close : '';
  final space = style.inside.isNotEmpty ? ' ' : '';
  return '"\'‘’.-$own${style.spaceBefore.keys.join()}$space';
}

/// The marks whose plain space before them the style rewrites — which the
/// transform can only do if it is handed that space.
String _rewritesSpaceBefore(QuoteStyle style) =>
    '"${style.setsOwnMarks ? style.close : ''}${style.spaceBefore.keys.join()}';

final Expando<({String triggers, String spaced})> _sets = Expando();

({String triggers, String spaced}) _setsOf(QuoteStyle style) =>
    _sets[style] ??= (triggers: _triggersOf(style), spaced: _rewritesSpaceBefore(style));

bool _hasTrigger(String text, QuoteStyle style) {
  final triggers = _setsOf(style).triggers;
  for (var i = 0; i < text.length; i++) {
    if (triggers.contains(text[i])) return true;
  }
  return false;
}

/// Recover the edit between two editor values and apply the project's
/// typography to it. Re-consumes whatever prefix already in the document the
/// keystroke completes — the ".." before a third dot, the "-" before a second
/// dash, the plain space before a mark the style spaces — so the sequence
/// collapses across keystrokes. Returns null when the edit needs no
/// substitution.
SmartEdit? applySmartEdit(String prev, String next, TypographyMode mode) {
  final style = styleFor(mode);
  if (style == null || next == prev) return null;

  var prefix = 0;
  final maxPrefix = prev.length < next.length ? prev.length : next.length;
  while (prefix < maxPrefix && prev[prefix] == next[prefix]) {
    prefix++;
  }

  var suffix = 0;
  final maxSuffix = maxPrefix - prefix;
  while (suffix < maxSuffix && prev[prev.length - 1 - suffix] == next[next.length - 1 - suffix]) {
    suffix++;
  }

  var insertion = next.substring(prefix, next.length - suffix);
  if (!_hasTrigger(insertion, style)) return null;

  var replaceFrom = prefix;
  String before(int n) => replaceFrom >= n ? next.substring(replaceFrom - n, replaceFrom) : '';

  // A plain space typed straight after an opening mark is already there as
  // the mark's own space — swallow it without paying for the parity scan.
  if (insertion == ' ') {
    if (style.inside.isEmpty || before(1) != style.inside) return null;
    return SmartEdit(next.substring(0, replaceFrom) + next.substring(replaceFrom + 1), replaceFrom);
  }

  if (insertion.startsWith('.') && before(2) == '..') {
    replaceFrom -= 2;
    insertion = '..$insertion';
  }
  if (insertion.startsWith('-') && replaceFrom == prefix && before(1) == '-') {
    replaceFrom -= 1;
    insertion = '-$insertion';
  }
  if (_setsOf(style).spaced.contains(insertion[0]) && replaceFrom == prefix && before(1) == ' ') {
    replaceFrom -= 1;
    insertion = ' $insertion';
  }

  final contextBefore = next.substring(0, replaceFrom);
  final replacement = applyTypography(insertion, contextBefore, mode);
  if (replacement == insertion) return null;

  return SmartEdit(
    contextBefore + replacement + next.substring(next.length - suffix),
    replaceFrom + replacement.length,
  );
}
