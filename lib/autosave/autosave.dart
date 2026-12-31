import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../server/dto/projects.dart';
import '../server/projects/api.dart';
import 'draft_journal.dart';

/// How often dirty text goes to the server.
const Duration autosaveInterval = Duration(seconds: 5);

/// How long after the last keystroke the journal is written.
const Duration draftWriteDebounce = Duration(seconds: 1);

/// The single owner of "editor text reaches the server", for ONE document —
/// the RN `useAutosave` with its ids fixed at construction. Flushes on an
/// interval, on app background/lock, and on [dispose] (which is the chapter
/// switch and the room exit: the outgoing editor's autosave is disposed
/// before the next one exists, and its ids are its own). Journals dirty text
/// to disk so a process kill loses nothing: the draft is restored on the
/// next open if the server still holds the revision it was typed against, and
/// set aside for the author ([onSetAside]) if it doesn't.
///
/// Saves go through the raw `putDocument` call, never through a provider, so
/// nothing re-reads the document under the author's typing.
class Autosave with WidgetsBindingObserver {
  Autosave({
    required this.projectId,
    required this.documentId,
    required TextEditingController text,
    required this.onSaved,
    required this.onRestore,
    this.onSetAside,
    DraftJournal? journal,
    Future<DocumentDto> Function(String projectId, String documentId, String content)? save,
    this._saveRestored,
  }) : _text = text,
       _journal = journal ?? DraftJournal(),
       _save = save ?? putDocument {
    _seen = text.text;
    _text.addListener(_onText);
    _tick = Timer.periodic(autosaveInterval, (_) => flush());
    WidgetsBinding.instance.addObserver(this);
    _instances.add(this);
  }

  /// Every autosave whose page is up, or whose last write is still on its way.
  static final Set<Autosave> _instances = {};

  /// Resolves once no page of the book is holding words the server lacks, and
  /// throws what refused them. A page already closed cannot be asked again: a
  /// last write of its that failed is in the journal.
  static Future<void> settleProject(String projectId) async {
    for (final autosave in _instances.where((a) => a.projectId == projectId).toList()) {
      await autosave.settle();
      await autosave._quiet();
    }
  }

  @visibleForTesting
  static Future<void> journalsQuiet() => Future.wait([for (final autosave in _instances.toList()) autosave._quiet()]);

  final String projectId;
  final String documentId;
  final TextEditingController _text;
  final DraftJournal _journal;

  /// The write itself — `putDocument`, or a test's stand-in.
  final Future<DocumentDto> Function(String projectId, String documentId, String content) _save;

  /// The first write after a draft came back. The draft may have been restored
  /// over an offline copy, so this one names the version it was typed against
  /// and its owner decides what becomes of a newer one. Without it, [_save].
  final Future<DocumentDto> Function(String content, int baseVersion)? _saveRestored;

  /// The version a restored draft was typed against, until a write lands.
  int? _restoredOn;

  /// A write landed — the caller refreshes what reads word counts.
  final void Function(DocumentDto doc) onSaved;

  /// Other text is being put into the editor: a leftover draft, or an older
  /// version of the chapter.
  final void Function(String content) onRestore;

  /// Words left on this phone could not go back on the page, because it has
  /// moved on: they are in the journal's set-aside files, and the author is
  /// owed the news.
  final VoidCallback? onSetAside;

  /// A write is in flight.
  final ValueNotifier<bool> saving = ValueNotifier(false);

  /// Everything typed is on the server. Mid-save counts as unsaved — the
  /// tick appears when the write has actually landed.
  final ValueNotifier<bool> saved = ValueNotifier(false);

  /// Last server-confirmed content; null until the document has loaded.
  String? _savedText;
  int _serverVersion = 0;
  String? _inFlight;

  /// Every write on its way, each resolving with what refused it, or null.
  final Set<Future<Object?>> _writes = {};
  String _seen = '';
  Timer? _tick;
  Timer? _journalTimer;

  /// Journal writes and deletes, in order: a background write and the
  /// delete of the flush it precedes must not race on the file.
  Future<void> _journalOps = Future.value();

  /// The text last journaled, and how many times one has been.
  String? _journaled;
  int _journalings = 0;
  bool _restored = false;
  bool _disposed = false;

  bool get _dirty => _savedText != null && _text.text != _savedText;

  /// The server copy has been put into the editor. Called once.
  void loaded(DocumentDto doc) {
    _savedText = doc.content;
    _serverVersion = doc.version;
    _refreshSaved();
    unawaited(_restoreDraft(doc));
  }

  /// Send dirty text now. A flush already carrying this exact text is left
  /// to land; a failed one leaves `_savedText` stale so the next tick retries.
  void flush() {
    final current = _text.text;
    final savedText = _savedText;
    if (savedText == null || current == savedText) return;
    if (_inFlight == current) return;
    final restoredOn = _restoredOn;
    final saveRestored = _saveRestored;
    // One at a time while a draft is on its way back: a second write naming
    // the same version would take the first for another device's.
    if (restoredOn != null && saveRestored != null && _writes.isNotEmpty) return;
    _inFlight = current;
    _set(saving, true);
    _refreshSaved();
    final journalings = _journalings;
    final sent = restoredOn == null || saveRestored == null
        ? _save(projectId, documentId, current)
        : saveRestored(current, restoredOn);
    final write = sent
        .then<Object?>((doc) {
          _restoredOn = null;
          _serverVersion = doc.version;
          _savedText = current;
          // Words journaled while this was away are newer than it, and are
          // now typed against the version it made.
          final journaled = _journaled;
          final newer = _journalings != journalings && journaled != null && journaled != current;
          unawaited(newer ? _writeJournal(journaled) : _deleteJournal());
          if (kDebugMode) debugPrint('[autosave] Flushed (${current.length} chars)');
          onSaved(doc);
          return null;
        })
        .catchError((Object e) {
          debugPrint('[autosave] Flush failed — will retry on next tick: $e');
          return e;
        });
    _writes.add(write);
    unawaited(
      write.whenComplete(() {
        _writes.remove(write);
        if (_inFlight == current) _inFlight = null;
        _set(saving, false);
        _refreshSaved();
      }),
    );
  }

  /// Resolves once everything typed is on the server and no write is still in
  /// the air; throws what refused the last of them.
  Future<void> settle() async {
    while (!_disposed && (_dirty || _writes.isNotEmpty)) {
      flush();
      final refused = (await Future.wait(_writes.toList())).nonNulls.lastOrNull;
      // The write's own bookkeeping runs before the next look at it.
      await Future<void>.delayed(Duration.zero);
      if (refused != null && _dirty) throw refused;
    }
  }

  /// Put [content] in place of the page's text — an older version. The words
  /// it replaces are never only on the page: they reach the server first, and
  /// [keep] banks them there. Either failing throws with the page untouched.
  /// The new text is then dirty like any typing, so the journal holds it and
  /// the tick retries it if this first write fails.
  Future<void> replace(String content, {required Future<void> Function() keep}) async {
    String kept;
    // Words can still land while these are away (a late dictated chunk).
    do {
      await settle();
      kept = _text.text;
      await keep();
      if (_disposed) return;
    } while (_text.text != kept || _dirty || _writes.isNotEmpty);
    onRestore(content);
    flush();
  }

  /// No write of this page's is in the air, to the server or to the disk.
  Future<void> _quiet() async {
    while (_writes.isNotEmpty) {
      await Future.wait(_writes.toList());
    }
    await _journalOps;
  }

  void _onText() {
    final current = _text.text;
    if (identical(current, _seen) || current == _seen) return;
    _seen = current;
    _refreshSaved();
    _journalTimer?.cancel();
    if (!_dirty) {
      // Back to what the server has (an undo): a draft of the words taken
      // back would return them the next time the page opens.
      if (_journaled != null) {
        _journaled = null;
        unawaited(_deleteJournal());
      }
      return;
    }
    // Journal dirty text as it's typed (debounced), so even a hard kill with
    // no background transition loses at most the debounce window.
    _journalTimer = Timer(draftWriteDebounce, () => unawaited(_writeJournal(current)));
  }

  Future<void> _writeJournal(String content) {
    _journaled = content;
    _journalings++;
    final draft = DocumentDraft(
      content: content,
      baseVersion: _serverVersion,
      savedAt: DateTime.now().millisecondsSinceEpoch,
    );
    return _journalOps = _journalOps.then((_) => _journal.write(projectId, documentId, draft));
  }

  Future<void> _deleteJournal() => _journalOps = _journalOps.then((_) => _journal.delete(projectId, documentId));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused && state != AppLifecycleState.inactive && state != AppLifecycleState.hidden) {
      return;
    }
    // Going idle: journal first (the OS may kill the process before any
    // network finishes), then try the real flush in the background grace
    // window.
    if (_dirty) unawaited(_writeJournal(_text.text));
    flush();
  }

  // Once per opened document, after the server copy has loaded into the
  // editor: a leftover draft only exists because a flush never landed. It goes
  // back on the page if the page is still what it was typed against, which
  // marks the editor dirty, so the next tick flushes it; otherwise it is set
  // aside. In line with the journal's writes, or the first words typed here
  // could overwrite it before it was read.
  Future<void> _restoreDraft(DocumentDto doc) {
    if (_restored) return _journalOps;
    _restored = true;
    return _journalOps = _journalOps.then((_) async {
      final draft = await _journal.read(projectId, documentId);
      if (draft == null) return;
      if (draft.content == doc.content) return _journal.delete(projectId, documentId);
      final untouched = _seen == doc.content;
      // Already closed: the next open puts it back, or says what became of it.
      if (_disposed && untouched) return;
      if (draft.baseVersion != doc.version || !untouched) {
        if (await _journal.setAside(projectId, documentId) && !_disposed) onSetAside?.call();
        return;
      }
      if (kDebugMode) debugPrint('[autosave] Restored draft (${draft.content.length} chars)');
      _journaled = draft.content;
      _restoredOn = draft.baseVersion;
      onRestore(draft.content);
    });
  }

  void _refreshSaved() {
    if (_disposed) return;
    _set(saved, _savedText != null && !saving.value && _text.text == _savedText);
  }

  void _set(ValueNotifier<bool> notifier, bool value) {
    if (!_disposed) notifier.value = value;
  }

  /// Flushes what is dirty, then stops. The flush in flight outlives this
  /// object on purpose — it is the chapter-switch and room-exit save. It is
  /// journaled first: nothing is left to retry it if it fails.
  void dispose() {
    if (_disposed) return;
    _journalTimer?.cancel();
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _text.removeListener(_onText);
    if (_dirty) unawaited(_writeJournal(_text.text));
    flush();
    _disposed = true;
    unawaited(_quiet().whenComplete(() => _instances.remove(this)));
    saving.dispose();
    saved.dispose();
  }
}
