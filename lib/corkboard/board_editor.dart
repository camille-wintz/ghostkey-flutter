import 'dart:async';

import 'package:flutter/foundation.dart';

import '../autosave/field_autosave.dart';
import '../core/ids.dart';
import '../server/corkboard/api.dart';
import '../server/dto/corkboard.dart';
import '../server/errors.dart';
import 'board_math.dart';

/// One open board on the phone: its blocks, what is picked, and the
/// autosave — the desk's `useMoodboard`. Every edit is a pure function from
/// board_math applied here, then the whole block list goes to the server
/// after the field debounce (the board's PATCH takes the list whole). Flushed
/// on dispose, so leaving the board never loses the last move.
class BoardEditor extends ChangeNotifier {
  BoardEditor({required this.projectId, required Board board})
    : boardId = board.id,
      name = board.name,
      blocks = board.blocks;

  final String projectId;
  final String boardId;
  String name;
  List<BoardBlock> blocks;

  /// The block the author tapped, if any.
  String? picked;

  FieldSaveStatus status = FieldSaveStatus.saved;
  String? error;

  Timer? _timer;
  Future<void>? _inFlight;
  bool _dirty = false;
  bool _disposed = false;

  BoardBlock? get pickedBlock => blocks.where((b) => b.id == picked).firstOrNull;

  void pick(String? id) {
    if (picked == id) return;
    picked = id;
    _notify();
  }

  void _edit(List<BoardBlock> next) {
    if (identical(next, blocks)) return;
    blocks = next;
    _dirty = true;
    status = FieldSaveStatus.dirty;
    _timer?.cancel();
    _timer = Timer(fieldSaveDebounce, flush);
    _notify();
  }

  /// A loose note where the author is looking. Answers its id.
  String addNote(double x, double y) {
    final id = newId();
    _edit(withNote(blocks, id, x, y));
    picked = id;
    return id;
  }

  /// A new idea wired under [parentId], where the tidy would put it.
  String growFrom(String parentId, Heights heights) {
    final parent = blocks.firstWhere((b) => b.id == parentId);
    final at = grownAt(blocks, parent, heights);
    final id = newId();
    _edit(withNote(blocks, id, at.x, at.y, plugged: Plug(parentId, Slot.right), tint: parent.tint));
    picked = id;
    return id;
  }

  /// A library item pinned beside the picked block, or at [x],[y].
  void pin(String itemId, double x, double y) {
    final id = newId();
    _edit(withPlacement(blocks, id, itemId, x, y));
    picked = id;
  }

  void write(String id, String words) => _edit(withNoteWords(blocks, id, words));
  void moveBy(String id, double dx, double dy) => _edit(moveBranchBy(blocks, id, dx, dy));
  void wire(String childId, String parentId) => _edit(wireUnder(blocks, childId, parentId));
  void unwire(String id) => _edit([for (final b in blocks) b.id == id ? b.copyWith(unplug: true) : b]);
  void tidy(Heights heights) => _edit(arrangeTrees(blocks, heights));

  void remove(String id) {
    if (picked == id) picked = null;
    _edit(removeBlock(blocks, id));
  }

  /// Send the blocks now, if anything changed since the last save.
  Future<void> flush() async {
    _timer?.cancel();
    await _inFlight;
    if (!_dirty) return;
    _dirty = false;
    status = FieldSaveStatus.saving;
    _notify();
    final write = _write(blocks);
    _inFlight = write;
    await write;
    if (identical(_inFlight, write)) _inFlight = null;
  }

  Future<void> _write(List<BoardBlock> sent) async {
    try {
      await patchBoard(projectId, boardId, blocks: sent);
      error = null;
      status = _dirty ? FieldSaveStatus.dirty : FieldSaveStatus.saved;
    } catch (e) {
      _dirty = true;
      error = messageFor(e);
      status = FieldSaveStatus.failed;
    }
    _notify();
  }

  Future<void> rename(String next) async {
    await patchBoard(projectId, boardId, name: next);
    name = next;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_dirty) unawaited(flush());
    super.dispose();
  }
}
