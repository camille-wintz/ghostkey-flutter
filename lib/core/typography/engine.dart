// The smart-typography transform: quotes in the project's style, the spacing
// that style asks for, `--` and `...`, and a curled apostrophe. One engine
// for every style — it reads the row and never asks which style it is. A port
// of the server's `lib/typography/engine.ts`; `cases.json` pins both to the
// same answers (test/core/typography_test.dart).

import 'styles.dart';

const String _nbsp = '\u00A0';
const String _nnbsp = '\u202F';

final RegExp _wordChar = RegExp(r'[\p{L}\p{N}]', unicode: true);
final RegExp _takesSpace = RegExp(r'[\p{L}\p{N}»”’)\]]', unicode: true);

bool _isWordChar(String? ch) => ch != null && _wordChar.hasMatch(ch);

/// What a spaced mark attaches to: a word, a digit, or the closing mark of
/// something — never another punctuation mark or a space.
bool _takesSpaceBefore(String? ch) => ch != null && _takesSpace.hasMatch(ch);

bool _isNoBreakSpace(String? ch) => ch == _nbsp || ch == _nnbsp;

final RegExp _digitEnd = RegExp(r'\d$');
final RegExp _schemeEnd = RegExp(r'(^|[^\p{L}])https?$', caseSensitive: false, unicode: true);

/// A colon the spacing rule leaves alone: a clock time (12:30) and a URL's
/// scheme (https://) are not the punctuation mark the rule is about.
bool _isBareColon(String before, String? next) =>
    _digitEnd.hasMatch(before) || next == '/' || _schemeEnd.hasMatch(before);

String _tail(String text) => text.length > 8 ? text.substring(text.length - 8) : text;

String? _lastChar(String text) => text.isEmpty ? null : text[text.length - 1];

String? _charAt(String text, int i) => i >= 0 && i < text.length ? text[i] : null;

class _QuoteState {
  bool doubleOpen = false;
  bool singleOpen = false;
}

/// Whether a single mark is an apostrophe rather than a quotation mark. Inside
/// a word (don't); after one at the end of the text, the keystroke being
/// typed; after one with no single quotation open, since a quotation never
/// opens straight after a letter (the dogs' bowls, Jess'.); and a ’ already
/// curled in front of one (’em, ’90s) — whoever curled it meant elision. A
/// ‘ keeps the word rule only: in a low-high style it is the closing mark.
bool _isApostrophe(String ch, String? prev, String? next, bool singleOpen) {
  if (ch == '‘') return _isWordChar(prev) && (next == null || _isWordChar(next));
  if (_isWordChar(prev)) return next == null || _isWordChar(next) || !singleOpen;
  return ch == '’' && _isWordChar(next);
}

_QuoteState _quoteStateFor(String text, QuoteStyle style) {
  final state = _QuoteState();
  String? prev;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    final next = _charAt(text, i + 1);
    if (ch == '"') {
      state.doubleOpen = !state.doubleOpen;
    } else if (style.openers.contains(ch)) {
      state.doubleOpen = true;
    } else if (style.closers.contains(ch)) {
      state.doubleOpen = false;
    } else if (ch == "'" || ch == '’') {
      // The text ends where the insertion starts, so a mark at its end is
      // judged as if something non-word followed — "‘Hi’" closed its quote.
      if (!_isApostrophe(ch, prev, next ?? '', state.singleOpen)) {
        state.singleOpen = ch == "'" ? !state.singleOpen : false;
      }
    } else if (style.singleOpeners.contains(ch)) {
      state.singleOpen = true;
    } else if (style.singleClosers.contains(ch)) {
      if (!(_isWordChar(prev) && _isWordChar(next))) state.singleOpen = false;
    }
    prev = ch;
  }
  return state;
}

/// Apply the project's typography to `text`, seeding quote parity from
/// `contextBefore` (the document up to the insertion point) so a quotation
/// opened earlier closes as one. `contextBefore` is read, never rewritten.
String applyTypography(String text, String contextBefore, TypographyMode mode) {
  final style = styleFor(mode);
  if (style == null) return text;
  final inside = style.inside;
  final spaced = inside.isNotEmpty;
  final state = _quoteStateFor(contextBefore, style);
  final result = StringBuffer();
  String out() => result.toString();

  // The TS original slices a possibly-empty string, which is a no-op there
  // and a range error here.
  void dropLast([int n = 1]) {
    final s = out();
    result
      ..clear()
      ..write(s.length > n ? s.substring(0, s.length - n) : '');
  }

  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    final current = out();
    final prev = _lastChar(current) ?? _lastChar(contextBefore);
    final next = _charAt(text, i + 1);

    if (ch == '"') {
      if (state.doubleOpen) {
        // A plain space typed before the closing mark becomes the mark's own
        // no-break space (« Bonjour » is the spaced form, not « Bonjour  »).
        if (spaced && _lastChar(current) == ' ') dropLast();
        result.write('$inside${style.close}');
      } else {
        result.write('${style.open}$inside');
        // …and one typed after the opening mark is swallowed the same way.
        if (spaced && next == ' ') i++;
      }
      state.doubleOpen = !state.doubleOpen;
    } else if (style.setsOwnMarks && ch == style.open) {
      // The opening mark typed or pasted as itself: give it its spacing.
      result.write('${style.open}$inside');
      // Its space typed after it, or already there (a pass over typeset text).
      if (next == ' ' || _isNoBreakSpace(next)) i++;
      state.doubleOpen = true;
    } else if (style.setsOwnMarks && ch == style.close) {
      if (_lastChar(current) == ' ') dropLast();
      result.write(_isNoBreakSpace(_lastChar(out())) ? style.close : '$inside${style.close}');
      state.doubleOpen = false;
    } else if (spaced && ch == ' ' && prev == inside) {
      // The space after the opening mark is already there — a second one is
      // a typo.
      continue;
    } else if (ch == "'" || ch == '‘' || ch == '’') {
      if (_isApostrophe(ch, prev, next, state.singleOpen)) {
        result.write('’');
      } else {
        result.write(state.singleOpen ? style.singleClose : style.singleOpen);
        state.singleOpen = !state.singleOpen;
      }
    } else if (ch == '-' && prev == '-') {
      dropLast();
      result.write(style.dash);
    } else if (ch == '.' && current.length >= 2 && current.endsWith('..')) {
      dropLast(2);
      result.write(style.ellipsis);
    } else if (ch == ':' && _isBareColon(_tail(contextBefore) + current, next)) {
      result.write(ch);
    } else if (style.spaceBefore.containsKey(ch)) {
      final space = style.spaceBefore[ch]!;
      final beforeSpace = current.length >= 2 ? current[current.length - 2] : _lastChar(contextBefore);
      if (_lastChar(current) == ' ' && _takesSpaceBefore(beforeSpace)) {
        dropLast();
        result.write('$space$ch');
      } else if (_takesSpaceBefore(prev)) {
        result.write('$space$ch');
      } else {
        result.write(ch);
      }
    } else {
      result.write(ch);
    }
  }
  return out();
}
