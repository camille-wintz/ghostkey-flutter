import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../server/dto/transcribe.dart';
import '../server/errors.dart';
import 'background_mode.dart';
import 'chunk_audio.dart';
import 'erase_silence.dart';
import 'notices.dart';
import 'policy.dart';
import 'recorder_channel.dart';
import 'seam_ledger.dart';
import 'transcribe.dart';

// One dictation session: the native recorder driven by the chunk policy,
// each finished chunk shipped to the server, the transcripts landed in the
// order they were spoken. Ported from ghostkey-mobile
// `src/audio/useChunkedRecorder.ts`, minus everything that existed only
// because that recorder stops and re-arms at every chunk (the interruption
// re-arm, the "recorder never reported metering" fallbacks, the
// expecting-finish handshake): here the mic runs once for the whole session
// and a chunk is a cut of its encoded stream (see policy.dart, and
// android/…/recorder/README.md).
//
// The dock reads this as a ChangeNotifier; the flow owns its lifetime.

class DictationSession extends ChangeNotifier with WidgetsBindingObserver {
  DictationSession({
    required this.projectId,
    required this.onTranscript,
    required this.previousText,
    this.onRefused,
    this.onQuotaSpent,
    this.onSettled,
  });

  final String projectId;

  /// A transcript, ready to land. Called in spoken order.
  final void Function(String text) onTranscript;

  /// The manuscript immediately before the insertion point, read fresh at the
  /// moment a chunk ships, so the cleanup pass can tell whether a quotation
  /// is already open.
  final String Function() previousText;

  /// A plan refusal will refuse every chunk: the flow closes the dock rather
  /// than let it keep recording what can never land.
  final void Function(ServerError error)? onRefused;

  /// The dictation left ran out mid-take: the recording was ended at the
  /// line, its last chunk shipped, and every chunk has now landed. Fires once.
  final void Function()? onQuotaSpent;

  /// The recording is not running (paused, stopped, auto-stopped) and every
  /// chunk it sent has landed or been given up. May fire more than once.
  final void Function()? onSettled;

  final NativeRecorder _native = NativeRecorder();
  final SessionPolicy _policy = SessionPolicy();
  final SeamLedger _ledger = SeamLedger();
  StreamSubscription<RecorderEvent>? _events;

  /// A native session is live (started, not yet stopped).
  bool _live = false;
  bool _paused = false;
  bool _cutting = false;
  bool _starting = false;
  BackgroundMode _mode = BackgroundMode.background;
  int _sessions = 0;
  int _lastElapsedMs = 0;
  int _durationBase = 0;

  // The dictation left, metered against `durationMs`: the take ends itself
  // when the clock reaches this, so its last chunk is admitted and lands
  // instead of being refused. Null when the plan does not count dictation.
  // Seeded from the quota read at the tap, then re-read from every chunk's
  // response — the server's own count after that chunk's charge, laid
  // against where that chunk ended — so rounding and erased silence never
  // drift the two apart.
  int? _limitMs;
  bool _quotaSpent = false;
  bool _quotaReported = false;

  // The session so far, in spoken order — appended as each chunk's transcript
  // LANDS (inside the ordered delivery chain), not as it is dispatched, so a
  // slow chunk never files its turn ahead of a faster one spoken later.
  final List<TranscriptTurn> _turns = [];

  // Chunks upload in parallel — a slow one must not stall the next — but
  // their transcripts land in the order they were spoken: each chunk's
  // insertion is chained behind the previous chunk's.
  Future<void> _delivery = Future<void>.value();

  // Every chunk's measured noise floor, oldest first — the session's memory
  // of the room when nobody is speaking. A chunk holding no speech cannot
  // answer that question about itself (its own quietest frames ARE the
  // room), so it is answered against this instead. See erase_silence.dart.
  final List<double> _floors = [];

  // A cut/pause/stop resolves with the path of the file being finished; its
  // `chunk` event follows on the capture thread's own time. Waiters by path,
  // and events that beat their waiter.
  final Map<String, Completer<RecorderChunk?>> _waiters = {};
  final Map<String, RecorderChunk> _early = {};

  // ── What the dock draws ───────────────────────────────────────────────────

  bool get isRecording => _live && !_paused;
  bool get isPaused => !isRecording;
  bool get isProcessing => _policy.pending > 0;
  List<double> levels = List<double>.filled(DictationPolicy.waveBars, 0);
  int durationMs = 0;
  DockNotice? notice;
  bool _disposed = false;

  /// Resolves when every chunk in flight has landed or been given up. The
  /// flow disposes the session after this, not at Done.
  Future<void> get drained => _delivery;

  // ── Start / pause / resume / stop ─────────────────────────────────────────

  /// Meter this take against [remainingSeconds] of dictation, or leave it
  /// unmetered with null. Call before [start].
  void meterQuota(int? remainingSeconds) {
    _limitMs = remainingSeconds == null ? null : durationMs + remainingSeconds * 1000;
  }

  bool get _quotaReached {
    final limit = _limitMs;
    return limit != null && durationMs >= limit;
  }

  /// Begin (or, after an auto-stop, begin again). No-op while live.
  Future<void> start() async {
    if (_live || _starting || _disposed) return;
    if (_quotaReached) {
      _quotaSpent = true;
      _settleIfIdle();
      return;
    }
    _starting = true;
    try {
      final perms = await _native.permissions();
      if (!perms.microphone && !await _native.requestMicrophone()) {
        _setNotice(microphoneDeniedNotice);
        return;
      }
      _mode = await chooseBackgroundMode(_native);

      _events ??= _native.events.listen(_onEvent);
      _sessions += 1;
      final sessionId = '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-$_sessions';
      final started = _native.events
          .firstWhere((e) => e is RecorderStarted || e is RecorderError)
          .timeout(const Duration(seconds: 6));
      await _native.start(RecorderOptions(sessionId: sessionId));
      final event = await started;
      if (event is RecorderError) {
        _setNotice(recorderFailedNotice(event.message));
        return;
      }
      final startedEvent = event as RecorderStarted;
      if (!startedEvent.backgroundCapable && _mode == BackgroundMode.background) {
        _mode = BackgroundMode.foreground;
      }
      _live = true;
      _paused = false;
      _lastElapsedMs = 0;
      _durationBase = durationMs;
      _policy.startSession(_now);
      // A new take is a new room, and both readings of it start empty: the
      // live one the policy judges samples against, and the pooled chunk
      // floors the silence pass judges whole chunks against.
      _policy.room.reset();
      _floors.clear();
      WidgetsBinding.instance.addObserver(this);
      notifyListeners();
    } on RecorderStartException catch (e) {
      _setNotice(e.code == 'microphone_denied' ? microphoneDeniedNotice : recorderFailedNotice(e.message));
    } on TimeoutException {
      _setNotice(recorderFailedNotice('It did not start in time.'));
    } finally {
      _starting = false;
    }
  }

  /// Pause: the running chunk is cut and shipped; the mic stays open so
  /// resuming has no seam. A paused session is not clocked — idle and the
  /// ceiling restart on resume, as the RN app's play-after-pause did.
  Future<void> pause() async {
    if (!_live || _paused) return;
    _paused = true;
    notifyListeners();
    final voiced = _policy.chunkVoiced;
    final chunk = await _finishChunk(_native.pause);
    _handleFinished(chunk, voiced);
    _settleIfIdle();
  }

  /// Play: resume the paused native session, or start a new one after an
  /// auto-stop. The insertion point and the session turns carry over.
  Future<void> resume() async {
    notice = null;
    if (_live && _paused) {
      await _native.resume();
      _paused = false;
      _policy.startSession(_now);
      notifyListeners();
      return;
    }
    await start();
  }

  /// Done. Chunks still in flight keep landing after this resolves.
  Future<void> stop() async {
    if (!_live) return;
    await _end(null);
  }

  // ── Events from the recorder ──────────────────────────────────────────────

  void _onEvent(RecorderEvent e) {
    switch (e) {
      case RecorderLevel():
        _onLevel(e);
      case RecorderChunk():
        _onChunk(e);
      case RecorderStopped():
        _onStopped(e);
      case RecorderError():
        if (_live) _setNotice(recorderFailedNotice(e.message));
      case RecorderStarted():
        break;
    }
  }

  void _onLevel(RecorderLevel e) {
    final sampleMs = (e.elapsedMs - _lastElapsedMs).clamp(0, 1000);
    _lastElapsedMs = e.elapsedMs;
    durationMs = _durationBase + e.elapsedMs;
    levels = [...levels.skip(1), DictationPolicy.normalizeDb(e.db)];
    notifyListeners();
    if (!_live || _paused || _cutting) return;
    if (_quotaReached) {
      _endForQuota();
      return;
    }
    switch (_policy.onLevel(db: e.db, nowMs: _now, sampleMs: sampleMs)) {
      case KeepGoing():
        break;
      case CutChunk():
        unawaited(_cut());
      case EndSession(:final reason):
        unawaited(_end(reason));
    }
  }

  Future<void> _cut() async {
    if (_cutting) return;
    _cutting = true;
    try {
      final voiced = _policy.chunkVoiced;
      final chunk = await _finishChunk(_native.cut);
      _handleFinished(chunk, voiced);
      _policy.startChunk(_now);
    } finally {
      _cutting = false;
    }
  }

  void _onChunk(RecorderChunk e) {
    _ledger.add(index: e.index, startFrame: e.startFrame, endFrame: e.endFrame);
    final waiter = _waiters.remove(e.path);
    if (waiter != null) {
      waiter.complete(e);
      return;
    }
    if (_cutting || _paused) {
      // The event beat the method result; the waiter picks it up.
      _early[e.path] = e;
      return;
    }
    // Finished by the native side (the notification's Stop, a task removal):
    // judged by its own count, since this side's may not have seen its last
    // levels.
    _handleFinished(e, e.heardSpeech || _policy.chunkVoiced);
  }

  void _onStopped(RecorderStopped e) {
    // Anyone still waiting for a file is not getting one.
    for (final w in _waiters.values) {
      if (!w.isCompleted) w.complete(null);
    }
    _waiters.clear();
    if (kDebugMode) {
      final report = _ledger.report(samplesIn: e.samplesIn, framesOut: e.framesOut);
      debugPrint('[dictation] ${report ?? 'seam clean: ${_ledger.chunkCount} chunk(s), ${e.framesOut} frames'}');
    }
    if (e.reason == NativeStopReason.client) return;
    // The native side ended the session on its own.
    if (!_live) return;
    _live = false;
    _paused = false;
    WidgetsBinding.instance.removeObserver(this);
    switch (e.reason) {
      case NativeStopReason.notification:
        _setNotice(autoStopNotice(AutoStopReason.stopped));
      case NativeStopReason.error:
        _setNotice(recorderFailedNotice('Something went wrong with the microphone.'));
      case NativeStopReason.taskRemoved:
      case NativeStopReason.restarted:
      case NativeStopReason.destroyed:
      case NativeStopReason.client:
        notifyListeners();
    }
    _settleIfIdle();
  }

  /// Ask the native side to finish the running chunk and wait for its event.
  Future<RecorderChunk?> _finishChunk(Future<String?> Function() op) async {
    final path = await op();
    if (path == null) return null;
    final early = _early.remove(path);
    if (early != null) return early;
    final completer = _waiters.putIfAbsent(path, Completer<RecorderChunk?>.new);
    try {
      return await completer.future.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      _waiters.remove(path);
      debugPrint('[dictation] chunk did not finalise: $path');
      return null;
    }
  }

  /// A finished file: ship it if it held speech, otherwise delete it without
  /// a round trip or the charge.
  void _handleFinished(RecorderChunk? chunk, bool voiced) {
    if (chunk == null) return;
    if (voiced) {
      _policy.noteActivity(_now);
      _dispatch(chunk.path);
    } else {
      unawaited(_delete(chunk.path));
    }
  }

  /// The clock reached the allowance's line: end the take the way Done does, so
  /// the running chunk ships and lands; the flow is told once it has.
  void _endForQuota() {
    if (_quotaSpent || !_live) return;
    _quotaSpent = true;
    debugPrint('[dictation] quota reached — ending the take');
    unawaited(_end(null));
  }

  Future<void> _end(AutoStopReason? reason) async {
    if (!_live) return;
    _live = false;
    _paused = false;
    WidgetsBinding.instance.removeObserver(this);
    if (reason != null) {
      debugPrint('[dictation] session auto-stopped (${reason.name})');
      _setNotice(autoStopNotice(reason));
    } else {
      notifyListeners();
    }
    final voiced = _policy.chunkVoiced;
    final chunk = await _finishChunk(_native.stop);
    _handleFinished(chunk, voiced);
    _settleIfIdle();
  }

  // A foreground-only session meeting the lock screen: without a visible
  // notification nothing should record in the background, so the session
  // ends and the dock says why. A background session is meant to outlive
  // the lock and ignores this.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused || _mode != BackgroundMode.foreground) return;
    if (_live && !_paused) unawaited(_end(AutoStopReason.locked));
  }

  // ── Upload and delivery ───────────────────────────────────────────────────

  void _dispatch(String path) {
    _policy.pending += 1;
    notifyListeners();
    // Where on the take's clock this chunk ended — what its response's
    // remaining seconds are counted from.
    final endedAtMs = durationMs;
    final result = _transcribe(path);
    // The chain only attaches its handler when this chunk's turn comes; an
    // earlier rejection would surface as unhandled in the meantime.
    result.catchError((Object _) => _nothingSent);
    _delivery = _delivery.then((_) async {
      try {
        final (:turn, :answered, :quotaRemaining) = await result;
        if (answered) _remeter(quotaRemaining, endedAtMs);
        if (turn.cleaned.isNotEmpty) {
          _policy.noteActivity(_now);
          _turns.add(turn);
          if (_turns.length > DictationPolicy.sessionTurns) _turns.removeAt(0);
          onTranscript(turn.cleaned);
        }
      } catch (e) {
        _onChunkLost(e);
      } finally {
        _policy.pending = (_policy.pending - 1).clamp(0, 1 << 30);
        if (!_disposed) notifyListeners();
        _settleIfIdle();
      }
    });
  }

  /// The server's count after a chunk, laid against where that chunk ended.
  /// Applied in spoken order, so the latest chunk's reading is the one held.
  void _remeter(int? quotaRemaining, int endedAtMs) {
    _limitMs = quotaRemaining == null ? null : endedAtMs + quotaRemaining * 1000;
    if (_live && !_cutting && _quotaReached) _endForQuota();
  }

  static const ({TranscriptTurn turn, bool answered, int? quotaRemaining}) _nothingSent = (
    turn: TranscriptTurn(verbatim: '', cleaned: ''),
    answered: false,
    quotaRemaining: null,
  );

  /// Ship one chunk, retrying what may pass. The file goes either way.
  /// `answered` is whether the server sent a quota reading with it, and so
  /// whether `quotaRemaining` is one at all.
  Future<({TranscriptTurn turn, bool answered, int? quotaRemaining})> _transcribe(String path) async {
    try {
      // The silence comes out BEFORE the chunk is sent, never after the text
      // comes back: the transcription model invents words over non-speech,
      // and what it invents reaches the server's faithfulness gate already
      // agreeing with itself, so nothing downstream can tell that prose from
      // dictation. See erase_silence.dart. It answers `dropped` only when the
      // whole chunk stood inside its own noise floor, or when its audio could
      // not be read at all — a second opinion on `chunkVoiced`, taken per
      // region and relative to this room rather than against a fixed level.
      final prepared = await prepareChunk(path, sessionFloor: sessionFloorOf(_floors), recorder: _native);
      // Pooled before the verdict is read, and a dropped chunk's reading is
      // pooled too — a chunk that turned out to be nothing but room is the
      // cleanest measurement of that room the session will get.
      if (prepared.floor > 0) {
        _floors.add(prepared.floor);
        if (_floors.length > sessionFloorChunks) _floors.removeAt(0);
      }
      final audio = prepared.payload;
      if (audio == null) {
        debugPrint('[dictation] chunk dropped — ${prepared.dropped}');
        return _nothingSent;
      }
      if (prepared.removedMs > 0) {
        debugPrint('[dictation] erased ${prepared.removedMs}ms of silence from a chunk');
      }
      for (var attempt = 0; ; attempt++) {
        try {
          // Read per attempt, not once: a chunk that retries through a
          // network blip should carry the document as it stands now, since
          // anything that landed while it was failing sits between it and
          // its own context. The turns are read the same way: chunks upload
          // in parallel, so a chunk's history is whatever has landed by the
          // time it ships. The AUDIO is not: it was read, judged and (where
          // it helped) rebuilt once, before the first attempt, and a retry
          // re-uploads that same payload rather than decoding it again.
          final before = previousText();
          final previous = before.length > DictationPolicy.previousChars
              ? before.substring(before.length - DictationPolicy.previousChars)
              : before;
          final res = await transcribeAudioChunk(
            audio,
            projectId: projectId,
            previous: previous,
            turns: List.of(_turns),
          );
          _setReachable(true);
          return (
            turn: TranscriptTurn(cleaned: res.text, verbatim: res.verbatim),
            answered: res.quotaRead,
            quotaRemaining: res.quotaRemaining,
          );
        } catch (e) {
          // Said on the first failed attempt, not after the last: the writer
          // is still talking, and what they say next is what the retries decide.
          if (_isConnectionFailure(e)) _setReachable(false);
          if (attempt >= DictationPolicy.retryDelaysMs.length || !_isRetryable(e)) rethrow;
          debugPrint('[dictation] transcribe failed (attempt ${attempt + 1}) — retrying: $e');
          await Future<void>.delayed(Duration(milliseconds: DictationPolicy.retryDelaysMs[attempt]));
        }
      }
    } finally {
      await _delete(path);
    }
  }

  static bool _isRetryable(Object e) {
    if (e is! ServerError) return true; // thrown below the wire — network-shaped
    return e.status >= 500 || e.code == 'network_error' || e.code == 'rate_limited';
  }

  static bool _isConnectionFailure(Object e) => e is ServerError && e.code == 'network_error';

  /// Raise the connection warning when an upload finds no network, and take
  /// it down when one lands again — only that warning: a loss that happened
  /// meanwhile stays said.
  void _setReachable(bool reachable) {
    if (_disposed) return;
    if (!reachable) {
      if (!identical(notice, connectionDownNotice)) _setNotice(connectionDownNotice);
    } else if (identical(notice, connectionDownNotice)) {
      notice = null;
      notifyListeners();
    }
  }

  void _onChunkLost(Object e) {
    debugPrint('[dictation] chunk lost: $e');
    if (_disposed) return;
    // Both refusals refuse every chunk after this one too — the allowance's
    // dictation spent is as final as a plan without it — so stop listening
    // rather than keep losing the writer's words.
    if (e is ServerError && (e.code == 'plan_insufficient' || e.code == 'quota_exceeded')) {
      onRefused?.call(e);
      return;
    }
    _setNotice(_isConnectionFailure(e) ? lostToConnectionNotice : lostChunkNotice(messageFor(e)));
  }

  Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } catch (_) {
      // Already gone, or the sweep's on the next launch.
    }
  }

  // ── Plumbing ──────────────────────────────────────────────────────────────

  void _settleIfIdle() {
    if (isRecording || _policy.pending > 0) return;
    onSettled?.call();
    if (_quotaSpent && !_quotaReported && !_disposed) {
      _quotaReported = true;
      onQuotaSpent?.call();
    }
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;

  void _setNotice(DockNotice n) {
    notice = n;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_events?.cancel());
    _events = null;
    super.dispose();
  }
}
