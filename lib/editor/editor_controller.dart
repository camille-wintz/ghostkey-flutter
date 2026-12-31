import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/splice.dart';
import '../core/typography.dart';

/// One change to the document: the text before and the text after. Consumers
/// that keep a position in the text (the dictation insertion point) map it
/// through these, in order.
class TextEdit {
  const TextEdit(this.prev, this.next, {this.splice});
  final String prev;
  final String next;

  /// Exactly where it was made, when the writer said so. The two texts alone
  /// can't always tell: a paragraph added between two blank lines reads the
  /// same on either side of one.
  final Splice? splice;
}

/// The page's text, owned once.
///
/// The [textController] is what the page's `TextField` is bound to; every
/// other party (dictation, scan, the format bar) goes through the methods
/// here and is reported on [edits] like a keystroke is. Smart typography runs
/// on every USER change through [inputFormatter] — the page's field must carry
/// it — so a `--` that became a dash is one edit of its final length.
/// Programmatic inserts land raw; a caller wanting the project's typography
/// applies `applyTypography` itself before calling [insertAt].
///
/// This notifier fires for [capturing] changes only — never per keystroke —
/// so a widget listening to it can hold the field without rebuilding it on
/// every character. Text listeners belong on [textController] or [edits].
///
/// Whether the field takes keystrokes is NOT here: that is the page's, and
/// the page alone decides when its keyboard is up.
class EditorController extends ChangeNotifier {
  EditorController({required this.typography, String text = ''})
    : _textController = TextEditingController.fromValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      ),
      _lastText = text {
    _textController.addListener(_onValue);
    inputFormatter = _SmartTypographyFormatter(this);
  }

  /// The project's quote style. Settable: a project setting can change under
  /// an open page.
  TypographyMode typography;

  /// The formatter that runs smart typography on typed input. The page's
  /// `TextField` passes it in `inputFormatters`; programmatic changes never
  /// go through it.
  late final TextInputFormatter inputFormatter;

  final TextEditingController _textController;
  final StreamController<TextEdit> _edits = StreamController.broadcast(sync: true);
  String _lastText;
  bool _capturing = false;
  bool _disposed = false;
  _Replacement? _replacement;

  /// The splice being written, for the edit it is reported as.
  Splice? _splice;

  TextEditingController get textController => _textController;

  String get text => _textController.text;

  TextSelection get selection => _textController.selection;

  /// The caret, clamped to the text.
  int get caret => _textController.selection.extentOffset.clamp(0, text.length);

  /// A capture session owns the editor: dictation's dock is open. It does not
  /// lock the text — the writer keeps their caret and their keyboard through a
  /// session, and the anchor maps whatever they do — it says only that one
  /// session is already running, so a second capture does not start on top of
  /// it and the tools that would start one draw dimmed.
  bool get capturing => _capturing;
  set capturing(bool value) {
    if (_capturing == value) return;
    _capturing = value;
    notifyListeners();
  }

  /// Every change to the text, after it is applied.
  Stream<TextEdit> get edits => _edits.stream;

  /// Replace the whole document — a load, a restore. NOT reported on [edits]:
  /// nothing that held a position in the old text can keep it.
  void setText(String text, {int? caret}) {
    _checkAlive();
    final offset = (caret ?? text.length).clamp(0, text.length);
    _lastText = text;
    _replacement = null;
    _textController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  /// Insert at `offset`, raw. With `moveCaret` the caret lands after the
  /// insert; without, the selection keeps its place in the text around it.
  void insertAt(int offset, String insert, {bool moveCaret = true}) {
    _checkAlive();
    final current = text;
    final at = offset.clamp(0, current.length);
    final next = current.replaceRange(at, at, insert);
    final selection = moveCaret
        ? TextSelection.collapsed(offset: at + insert.length)
        : _shifted(_textController.selection, at, insert.length);
    _write((from: at, to: at, length: insert.length), TextEditingValue(text: next, selection: selection));
  }

  /// Replace `[start, end)` with `replacement`. With `moveCaret` the caret
  /// lands after it; without, the selection keeps its place in the text
  /// around it (a position inside the replaced range lands after it).
  void replaceRange(int start, int end, String replacement, {bool moveCaret = true}) {
    _checkAlive();
    final current = text;
    final from = start.clamp(0, current.length);
    final to = end.clamp(from, current.length);
    final next = current.replaceRange(from, to, replacement);
    _write(
      (from: from, to: to, length: replacement.length),
      TextEditingValue(
        text: next,
        selection: moveCaret
            ? TextSelection.collapsed(offset: from + replacement.length)
            : _replaced(_textController.selection, from, to, replacement.length),
      ),
    );
  }

  void _write(Splice splice, TextEditingValue value) {
    _splice = splice;
    try {
      _textController.value = value;
    } finally {
      _splice = null;
    }
  }

  /// Replace `[from, to)` with `replacement`, raw, but only while the document
  /// is still [document]; otherwise nothing is written and the answer is
  /// false. One edit, which [undoReplacement] takes back whole, selecting
  /// [reselect] (or what was replaced).
  bool replaceIfUnchanged(String document, int from, int to, String replacement, {TextSelection? reselect}) {
    _checkAlive();
    final before = text;
    if (before != document || from < 0 || to < from || to > before.length) return false;
    // Set ahead of the write: whatever hears of the edit can ask about it.
    _replacement = _Replacement(
      before: before,
      after: before.replaceRange(from, to, replacement),
      selection: reselect ?? TextSelection(baseOffset: from, extentOffset: to),
    );
    replaceRange(from, to, replacement);
    return true;
  }

  /// The last [replaceIfUnchanged] is still the last thing that happened to
  /// the text.
  bool get canUndoReplacement => _replacement?.after == text;

  /// Put back exactly what the last [replaceIfUnchanged] replaced, and
  /// the selection it was made from.
  void undoReplacement() {
    _checkAlive();
    final replacement = _replacement;
    if (replacement == null || replacement.after != text) return;
    _textController.value = TextEditingValue(text: replacement.before, selection: replacement.selection);
  }

  void _onValue() {
    final next = _textController.text;
    if (identical(next, _lastText) || next == _lastText) return;
    final prev = _lastText;
    _lastText = next;
    final splice = _splice;
    // Only the write itself: a change made by whoever hears of it is its own.
    _splice = null;
    _edits.add(TextEdit(prev, next, splice: splice));
  }

  void _checkAlive() {
    if (_disposed) throw StateError('EditorController used after dispose');
  }

  @override
  void dispose() {
    _disposed = true;
    _textController.removeListener(_onValue);
    _textController.dispose();
    unawaited(_edits.close());
    super.dispose();
  }
}

/// A write [EditorController.replaceIfUnchanged] made.
class _Replacement {
  const _Replacement({required this.before, required this.after, required this.selection});
  final String before;
  final String after;

  /// What to select in [before] when it comes back.
  final TextSelection selection;

  /// Whether going from [prev] to [next] is this write undone or redone.
  bool isStep(String prev, String next) => (prev == after && next == before) || (prev == before && next == after);
}

/// A selection with every position at or past `at` moved by `by`.
TextSelection _shifted(TextSelection selection, int at, int by) {
  if (!selection.isValid) return selection;
  int move(int p) => p < at ? p : p + by;
  return selection.copyWith(baseOffset: move(selection.baseOffset), extentOffset: move(selection.extentOffset));
}

/// A selection mapped through `[from, to)` becoming `length` characters.
TextSelection _replaced(TextSelection selection, int from, int to, int length) {
  if (!selection.isValid) return selection;
  int move(int p) => p < from ? p : (p >= to ? p + length - (to - from) : from + length);
  return selection.copyWith(baseOffset: move(selection.baseOffset), extentOffset: move(selection.extentOffset));
}

/// Smart typography as Flutter means it to be done: the formatter sees the
/// value before and after a user edit and answers with the value to keep,
/// caret included — so a substitution places the caret itself, with no
/// second round trip to the IME. `applySmartEdit` is the same transform the
/// desktop, the server and the RN app run; it recovers the edit from the two
/// texts, which keeps the four copies answering one fixture table.
class _SmartTypographyFormatter extends TextInputFormatter {
  _SmartTypographyFormatter(this.controller);
  final EditorController controller;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // The field's own undo comes through here as if it were typed, and must put
    // back the author's marks as they were.
    if (controller._replacement?.isStep(oldValue.text, newValue.text) ?? false) return newValue;
    final edit = applySmartEdit(oldValue.text, newValue.text, controller.typography);
    if (edit == null) return newValue;
    // The composing region is dropped: a substitution has rewritten what the
    // IME was composing, and a stale range over new text is what Gboard
    // fights over.
    return TextEditingValue(
      text: edit.text,
      selection: TextSelection.collapsed(offset: edit.cursor),
    );
  }
}
