import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/typography.dart';
import '../editor/editor_controller.dart';
import '../server/dto/inline_edit.dart';
import '../server/errors.dart';
import '../server/inline_edit/api.dart' as api;
import 'answer.dart';
import 'selected_text.dart';

/// The calls, so a test can answer for the server.
class InlineEditCalls {
  const InlineEditCalls();

  Future<List<String>> rephrase(String projectId, SelectedText s, {List<String>? shown}) {
    final (:before, :after) = s.around(s.from, s.to);
    return api.rephrase(projectId, text: s.text, before: before, after: after, shown: shown);
  }

  Future<List<ThesaurusAlternative>> thesaurus(String projectId, SelectedText s) {
    final (:from, :to) = s.sentence;
    final (:before, :after) = s.around(from, to);
    return api.thesaurus(
      projectId,
      word: s.text,
      sentence: s.document.substring(from, to),
      offset: s.from - from,
      before: before,
      after: after,
    );
  }

  Future<String> formatDialogue(String projectId, SelectedText s) => api.formatDialogue(projectId, s.text);

  Future<void> recordPick(String projectId, {required String before, required String after}) =>
      api.recordRephrasePick(projectId, before: before, after: after);
}

/// The selected-text tools over one open chapter: what the selection can be
/// asked, what came back, and the pick that puts it in the page.
///
/// An answer belongs to the exact selection in the exact text it was asked
/// about. It is shown only while both stand, so it comes back if the author
/// reselects the passage or undoes a pick, and it is never written into a
/// chapter that has changed since: not even elsewhere, as a dictated chunk
/// landing would.
class InlineEdit extends ChangeNotifier {
  InlineEdit({
    required this.projectId,
    required this.editor,
    required this.explain,
    required this.onSpent,
    this.calls = const InlineEditCalls(),
  }) {
    _document = editor.text;
    editor.textController.addListener(_onValue);
  }

  final String projectId;
  final EditorController editor;
  final InlineEditCalls calls;

  /// Shows a refusal that has a notice of its own (credits, the plan), and
  /// says whether it did.
  final bool Function(Object error) explain;

  /// A call was paid for.
  final VoidCallback onSpent;

  /// What the selection can be asked now; empty with nothing selected.
  final ValueNotifier<List<InlineEditKind>> offers = ValueNotifier(const []);

  SelectedText? _selection;
  SelectedText? _asked;
  InlineEditAnswer? _answer;
  int _request = 0;
  String _document = '';
  bool _moved = false;
  bool _picking = false;
  bool _picked = false;
  bool _disposed = false;

  /// What came back for the selection as it stands.
  InlineEditAnswer? get answer => _selection != null && _selection == _asked ? _answer : null;

  /// The text changed under an answer, which can no longer be used.
  bool get moved => _moved;

  /// A pick just landed and can be taken back.
  bool get undoable => _picked && editor.canUndoReplacement;

  void ask(InlineEditKind kind) {
    final selection = _selection;
    if (selection == null || !offers.value.contains(kind)) return;
    final request = ++_request;
    _asked = selection;
    _moved = false;
    _settle(Asking(kind));
    unawaited(
      _call(kind, selection).then<void>(
        (answer) {
          if (_disposed) return;
          onSpent();
          if (request == _request) _settle(answer);
        },
        onError: (Object e) {
          debugPrint('[inline-edit:${kind.name}] failed: $e');
          if (_disposed) return;
          final explained = explain(e);
          if (request == _request) _settle(explained ? null : Failed(kind, _lineFor(e)));
        },
      ),
    );
  }

  /// Five more versions, unlike the ones shown. Each round is paid for.
  void more() {
    final selection = _asked;
    final shown = answer;
    if (selection == null || shown is! Versions || shown.more != MoreVersions.ready) return;
    final request = _request;
    _settle(Versions(shown.versions, more: MoreVersions.loading));
    unawaited(
      calls
          .rephrase(projectId, selection, shown: [for (final v in shown.versions) v.sent])
          .then<void>(
            (texts) {
              if (_disposed) return;
              onSpent();
              if (request != _request) return;
              final versions = [...shown.versions, for (final text in texts) _fit(selection, text)];
              final full = texts.isEmpty || versions.length > maxRephraseShown;
              _settle(Versions(versions, more: full ? MoreVersions.ended : MoreVersions.ready));
            },
            onError: (Object e) {
              debugPrint('[inline-edit:rephrase] more failed: $e');
              if (_disposed) return;
              final explained = explain(e);
              if (request != _request) return;
              _settle(Versions(shown.versions, more: MoreVersions.ended, failure: explained ? null : _lineFor(e)));
            },
          ),
    );
  }

  /// Put [rewrite] in the page. Writes nothing, and says so, when the chapter
  /// is not the one it was written for.
  void pick(Rewrite rewrite) {
    final asked = _asked;
    if (asked == null) return;
    _picking = true;
    final landed = editor.replaceIfUnchanged(
      asked.document,
      rewrite.from,
      rewrite.to,
      rewrite.text,
      reselect: TextSelection(baseOffset: asked.from, extentOffset: asked.to),
    );
    _picking = false;
    _picked = landed;
    _moved = !landed;
    if (landed && _answer is Versions && rewrite.sent != asked.text) {
      unawaited(
        calls
            .recordPick(projectId, before: asked.text, after: rewrite.sent)
            // Best-effort: the version is in the page either way.
            .catchError((Object e) => debugPrint('[inline-edit:rephrase] pick not recorded: $e')),
      );
    }
    notifyListeners();
  }

  /// Take the last pick back. The passage is selected again, so what came back
  /// for it is there to pick from.
  void undo() {
    if (!undoable) return;
    editor.undoReplacement();
  }

  /// The author is done with the offer to undo.
  void dismiss() {
    _picked = false;
    _moved = false;
    notifyListeners();
  }

  Future<InlineEditAnswer> _call(InlineEditKind kind, SelectedText s) async => switch (kind) {
    InlineEditKind.rephrase => Versions([for (final text in await calls.rephrase(projectId, s)) _fit(s, text)]),
    InlineEditKind.thesaurus => OtherWords([
      for (final a in await calls.thesaurus(projectId, s))
        (rewrite: _fit(s, a.sentence, range: s.sentence), note: a.note),
    ]),
    InlineEditKind.dialogue => _dialogue(s, await calls.formatDialogue(projectId, s)),
  };

  /// The formatter parts paragraphs with an empty line, as imports write them;
  /// a page that parts them with one line break keeps its own way. The server
  /// checks that every word came back, not that a scene break between them did:
  /// an answer that lost one is no answer.
  InlineEditAnswer _dialogue(SelectedText s, String formatted) {
    if (!listEquals(wordlessLines(s.text), wordlessLines(formatted))) {
      debugPrint('[inline-edit:dialogue] the answer lost a line without words');
      return const Failed(InlineEditKind.dialogue, _nothingCameBack);
    }
    final singly = s.text.contains('\n') && !s.text.contains('\n\n');
    final rewrite = _fit(s, singly ? formatted.replaceAll('\n\n', '\n') : formatted);
    return DialogueSet(rewrite.text == rewrite.original ? null : rewrite);
  }

  /// Straight quotes come back; the book's own go in the page. Whether a quote
  /// is already open is read from the paragraph.
  Rewrite _fit(SelectedText s, String text, {({int from, int to})? range}) {
    final (:from, :to) = range ?? (from: s.from, to: s.to);
    final before = s.document.substring(s.paragraphFrom, from);
    return Rewrite(
      from: from,
      to: to,
      original: s.document.substring(from, to),
      text: _withoutDoubledMarks(s.document, from, to, applyTypography(text, before, editor.typography)),
      sent: text,
    );
  }

  /// [text] without a quotation mark the page already has right beside the
  /// range: a selection that stops short of its closing mark comes back with
  /// one of its own.
  static String _withoutDoubledMarks(String document, int from, int to, String text) {
    final original = document.substring(from, to);
    if (_opens.hasMatch(text) && !_opens.hasMatch(original) && _closes.hasMatch(document.substring(0, from))) {
      text = text.replaceFirst(_opens, '');
    }
    if (_closes.hasMatch(text) && !_closes.hasMatch(original) && _opens.hasMatch(document.substring(to))) {
      text = text.replaceFirst(_closes, '');
    }
    return text;
  }

  void _onValue() {
    final value = editor.textController.value;
    final changed = !identical(value.text, _document) && value.text != _document;
    final selection = SelectedText.of(value);
    if (!changed && selection == _selection) return;
    final had = answer != null;
    _document = value.text;
    _selection = selection;
    // Typing over the passage takes the selection with it, and the author
    // knows; a change that leaves it standing has to be said.
    _moved = changed && had && selection != null && answer == null;
    if (!_picking && (changed || selection != null)) _picked = false;
    _refresh();
  }

  void _settle(InlineEditAnswer? answer) {
    _answer = answer;
    _refresh();
  }

  void _refresh() {
    final shown = answer;
    final next = switch (shown) {
      Asking() => const <InlineEditKind>[],
      null || Failed() => _selection?.kinds ?? const <InlineEditKind>[],
      _ => [...?_selection?.kinds.where((kind) => kind != shown.kind)],
    };
    if (!listEquals(next, offers.value)) offers.value = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    editor.textController.removeListener(_onValue);
    offers.dispose();
    super.dispose();
  }
}

/// A quotation mark at the start or the end of a text, with the hard space
/// French sets inside it.
final RegExp _opens = RegExp('^[\\u00A0\\u202F]?["“”„«»‘’\'][\\u00A0\\u202F]?');
final RegExp _closes = RegExp('[\\u00A0\\u202F]?["“”„«»‘’\'][\\u00A0\\u202F]?\$');

const String _nothingCameBack = 'Nothing came back. Try again in a moment.';

/// Why nothing came back, where the reason is one the author can act on.
String _lineFor(Object e) => switch (e) {
  ServerError(code: 'network_error' || 'rate_limited' || 'account_suspended' || 'content_blocked' || 'refusal') =>
    messageFor(e),
  _ => _nothingCameBack,
};

final inlineEditCallsProvider = Provider<InlineEditCalls>((ref) => const InlineEditCalls());
