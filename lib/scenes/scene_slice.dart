import '../core/splice.dart';

// A scene opened on its own is a slice of its chapter's text, never a text of
// its own. These are the pure halves of that, the desk's `sceneSlice.ts`:
// taking the slice out, putting what was typed back, and following an edit
// made to the chapter underneath it.

/// Where an open scene sits in its chapter.
class SceneRange {
  const SceneRange({required this.start, required this.shown, required this.end});

  /// The range of a scene as it opens: without the blank lines that close it,
  /// which stay in the chapter between it and the next scene.
  factory SceneRange.open(String chapter, int start, int end) =>
      SceneRange(start: start, shown: start + chapter.substring(start, end).trimRight().length, end: end);

  final int start;

  /// Where the text on the page ends.
  final int shown;

  /// Where the scene ends, its closing blank lines (the seam to the next
  /// scene) included.
  final int end;

  String textIn(String chapter) => chapter.substring(start, shown);

  SceneRange shifted(int by) => SceneRange(start: start + by, shown: shown + by, end: end + by);
}

/// The chapter with the scene's shown text replaced by [value], and the range
/// it then has. The seam is kept; a scene that has a next one and no seam gets
/// a paragraph break, so the next scene's first line never runs into this
/// one's last.
({String chapter, SceneRange range}) writeSlice(String chapter, SceneRange range, String value) {
  final kept = chapter.substring(range.shown, range.end);
  final seam = kept.isEmpty && range.end < chapter.length ? '\n\n' : kept;
  final shown = range.start + value.length;
  return (
    chapter: chapter.replaceRange(range.start, range.end, value + seam),
    range: SceneRange(start: range.start, shown: shown, end: shown + seam.length),
  );
}

/// Whether going from [before] to [after] may have put text at the very top:
/// what the chapter's text alone would hand to the scene before.
bool typedAtTop(String before, String after) =>
    after.length > before.length &&
    (before.isEmpty || after.codeUnitAt(0) != before.codeUnitAt(0) || after.endsWith(before));

/// Where the scene sits once the chapter, [chapterLength] long, was edited
/// underneath it: words landing in it are its own, words landing around it
/// move it. Null for an edit across its edge, which leaves no telling what is
/// its own.
SceneRange? followSplice(SceneRange range, Splice edit, int chapterLength) {
  final by = edit.length - (edit.to - edit.from);
  if (edit.from < range.start) return edit.to <= range.start ? range.shifted(by) : null;
  // On the seam's far side is the next scene, unless there is no seam to be
  // on the far side of.
  final after = range.end > range.shown && range.end < chapterLength ? range.end : range.end + 1;
  if (edit.from >= after || (edit.from == range.end && edit.to > edit.from)) return range;
  if (edit.to > range.end) return null;
  // Words landing in the seam are brought onto the page, not left hidden.
  final shown = edit.to <= range.shown ? range.shown + by : edit.from + edit.length;
  return SceneRange(start: range.start, shown: shown, end: range.end + by);
}
