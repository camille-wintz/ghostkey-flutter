import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/splice.dart';
import '../editor/editor_controller.dart';
import '../server/dto/projects.dart';
import '../server/dto/scenes.dart';
import '../server/errors.dart';
import 'scene_slice.dart';

/// Which part of an open chapter is on the page: all of it, or one scene.
///
/// The chapter's own [EditorController] stays the one text. The autosave, the
/// journal, dictation, scan and a restored version hold that one and never
/// learn a scene is open. A scene is a second controller over its slice: what
/// is typed there is put back in the chapter as it is typed, and what lands in
/// the chapter by another way (a dictated chunk, minutes after the author moved
/// to another scene) moves or grows the slice.
class SceneView extends ChangeNotifier {
  SceneView({
    required this.chapter,
    required this.held,
    required this.read,
    required this.settle,
    required this.moveStart,
  }) {
    _edits = chapter.edits.listen(_onChapterEdit);
    chapter.addListener(_onChapter);
  }

  final EditorController chapter;

  /// The chapter's scenes as last read, without asking again.
  final List<Scene>? Function() held;

  /// The chapter's scenes, asked for now.
  final Future<List<Scene>> Function() read;

  /// Resolves once every word of the chapter is on the server.
  final Future<void> Function() settle;
  final Future<void> Function(String sceneId, {required int start, required int documentVersion}) moveStart;

  late final StreamSubscription<TextEdit> _edits;

  Scene? _scene;
  EditorController? _slice;
  SceneRange? _range;

  /// The slice before this one. Its field lets go of it a frame after the
  /// page changed, so it is kept until the next change.
  EditorController? _retired;

  /// The chapter changed since [held] was read: its ranges may not fit.
  bool _moved = false;
  bool _applying = false;
  bool _disposed = false;
  int _asks = 0;

  /// A scene whose top the author wrote above: once saved, the server is told
  /// where it starts. Outlives the scene being open, and this object.
  _Top? _top;
  Future<void>? _movingStart;

  /// The scene open on its own, as it was when it opened; null for the whole
  /// chapter.
  Scene? get scene => _scene;

  /// The text on the page.
  EditorController get page => _slice ?? chapter;

  /// Open one scene. False when the chapter no longer has it; throws when the
  /// words on the page could not be saved or the scenes not read.
  Future<bool> open(String sceneId) async {
    final ask = ++_asks;
    var scenes = _moved ? null : held();
    if (scenes == null || !_fits(scenes)) {
      String text;
      do {
        await settle();
        await _movingStart;
        if (_disposed || ask != _asks) return true;
        text = chapter.text;
        scenes = await read();
        if (_disposed || ask != _asks) return true;
        // Words can still land while the scenes are read (a dictated chunk).
      } while (chapter.text != text);
      _moved = false;
    }
    final scene = _fits(scenes) ? scenes.where((s) => s.id == sceneId).firstOrNull : null;
    if (scene == null) return false;
    _show(scene);
    return true;
  }

  /// Open the chapter whole. The caret keeps its place in the text.
  void openWhole() {
    _asks++;
    if (_slice == null) return;
    _drop();
    notifyListeners();
  }

  /// The chapter's text is about to be replaced whole: an older version, or a
  /// draft put back.
  void chapterReplaced() {
    _moved = true;
    _top = null;
    openWhole();
  }

  /// A save landed. The chapter's text alone gives a paragraph on a boundary
  /// to the scene before, so one typed at the top of a scene is claimed back.
  void saved(DocumentDto doc) {
    final top = _top;
    if (top == null || doc.content != chapter.text) return;
    // Kept until it lands: refused because a later save is on its way, or lost
    // offline, the next save carries it. Typing there again is a new claim.
    void done() {
      if (identical(_top, top)) _top = null;
    }

    _movingStart = moveStart(top.sceneId, start: top.start, documentVersion: doc.version).then(
      (_) => done(),
      onError: (Object e) {
        debugPrint('[scenes] boundary not moved: $e');
        if (e is ServerError && e.code == 'not_found') done();
      },
    );
  }

  bool _fits(List<Scene> scenes) =>
      scenes.isNotEmpty &&
      scenes.last.end == chapter.text.length &&
      scenes.every((s) => s.start >= 0 && s.start <= s.end && s.end <= chapter.text.length);

  void _show(Scene scene) {
    if (_slice != null) _drop();
    final range = SceneRange.open(chapter.text, scene.start, scene.end);
    final slice = EditorController(typography: chapter.typography, text: range.textIn(chapter.text))
      ..capturing = chapter.capturing;
    _scene = scene;
    _range = range;
    _slice = slice;
    slice.textController.addListener(_onSlice);
    _mirrorSelection(slice.selection, range);
    notifyListeners();
  }

  void _drop() {
    final slice = _slice!;
    slice.textController.removeListener(_onSlice);
    _retired?.dispose();
    _retired = slice;
    _slice = null;
    _scene = null;
    _range = null;
  }

  /// Something happened on the scene's page: the chapter follows, caret
  /// included, since dictation and scan start from the chapter's.
  void _onSlice() {
    final range = _range;
    final slice = _slice;
    if (_applying || range == null || slice == null) return;
    final value = slice.textController.value;
    final before = range.textIn(chapter.text);
    if (value.text == before) return _mirrorSelection(value.selection, range);

    if (range.start > 0 && typedAtTop(before, value.text)) _top = _Top(_scene!.id, range.start);
    final next = writeSlice(chapter.text, range, value.text);
    _range = next.range;
    _moved = true;
    _apply(
      () => chapter.textController.value = TextEditingValue(
        text: next.chapter,
        selection: _inChapter(value.selection, next.range),
      ),
    );
  }

  /// Something else wrote in the chapter: the page follows.
  void _onChapterEdit(TextEdit edit) {
    if (_applying) return;
    _moved = true;
    final splice = edit.splice ?? spliceBetween(edit.prev, edit.next);
    final by = splice.length - (splice.to - splice.from);
    final top = _top;
    if (top != null && splice.from < top.start) {
      splice.to <= top.start ? top.start += by : _top = null;
    }

    final range = _range;
    final slice = _slice;
    if (range == null || slice == null) return;
    final next = followSplice(range, splice, edit.prev.length);
    if (next == null) return openWhole();
    _range = next;
    if (range.start > 0 && splice.from == range.start && splice.to == splice.from) {
      _top = _Top(_scene!.id, range.start);
    }
    final text = next.textIn(edit.next);
    if (text == slice.text) return;
    final caret = chapter.selection;
    int place(int at) => (at - next.start).clamp(0, text.length);
    _apply(
      () => slice.textController.value = TextEditingValue(
        text: text,
        selection: caret.isValid
            ? caret.copyWith(baseOffset: place(caret.baseOffset), extentOffset: place(caret.extentOffset))
            : TextSelection.collapsed(offset: text.length),
      ),
    );
  }

  void _onChapter() => _slice?.capturing = chapter.capturing;

  void _mirrorSelection(TextSelection selection, SceneRange range) =>
      _apply(() => chapter.textController.selection = _inChapter(selection, range));

  TextSelection _inChapter(TextSelection selection, SceneRange range) => selection.isValid
      ? selection.copyWith(
          baseOffset: min(range.start + selection.baseOffset, range.shown),
          extentOffset: min(range.start + selection.extentOffset, range.shown),
        )
      : TextSelection.collapsed(offset: range.shown);

  void _apply(VoidCallback write) {
    _applying = true;
    try {
      write();
    } finally {
      _applying = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_edits.cancel());
    chapter.removeListener(_onChapter);
    _retired?.dispose();
    _slice?.dispose();
    super.dispose();
  }
}

/// Where a scene really starts, kept true through edits above it.
class _Top {
  _Top(this.sceneId, this.start);
  final String sceneId;
  int start;
}
