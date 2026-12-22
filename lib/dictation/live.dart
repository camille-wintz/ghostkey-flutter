import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../server/socket_auth.dart';

// One live dictation session: a socket to the server's /ws/dictation, fed the
// microphone as PCM frames and answering with words while they are spoken.
// The Dart twin of ghost-key `core/cloud/dictationStream.ts`.
//
// It keeps no transcript and no audio beyond what waits for the socket to
// open. What to do when it fails is the caller's (session.dart): the server
// can answer `feature_disabled`, or not know the path at all, and both read
// here as any other failure.

/// What a live session says back. Exactly one of [onClosed] and [onFailed]
/// fires, once, and nothing after it.
class LiveHandlers {
  const LiveHandlers({
    required this.onReady,
    required this.onPartial,
    required this.onCommitted,
    required this.onClosed,
    required this.onFailed,
  });

  /// The recognizer is listening.
  final void Function() onReady;

  /// What is being said right now. Replaces the last partial.
  final void Function(String text) onPartial;

  /// Final text, never trimmed: it may be exactly a paragraph break.
  final void Function(String text) onCommitted;

  /// The server heard it out: `ended`, `idle`, `time_limit` or `shutdown`.
  final void Function(String reason) onClosed;
  final void Function(String code) onFailed;
}

abstract interface class LiveDictation {
  /// PCM16LE mono at 16 kHz. Held until the socket opens.
  void send(Uint8List pcm);

  /// No more audio: the last words follow, then [LiveHandlers.onClosed].
  void end();

  /// Let go without waiting for anything; no handler fires after this.
  void abandon();

  /// Resolves once the session is over, however it ended.
  Future<void> get done;
}

/// Opens a session on [projectId], once [after] has resolved: the server holds
/// one live session per account, so a play has to let the pause before it
/// finish.
typedef OpenLive = LiveDictation Function(String projectId, LiveHandlers handlers, {Future<void>? after});

class LiveSocket implements LiveDictation {
  LiveSocket(this._projectId, this._handlers, {Future<void>? after}) {
    unawaited(_dial(after));
  }

  static const _connectTimeout = Duration(seconds: 8);

  /// The server's own flush is sub-second.
  static const _endGuard = Duration(seconds: 10);

  /// A phone changing networks leaves a socket that takes bytes and answers
  /// nothing; an unanswered ping is how it is told from a quiet one.
  static const _ping = Duration(seconds: 5);

  final String _projectId;
  final LiveHandlers _handlers;
  final List<Uint8List> _waiting = [];
  final Completer<void> _done = Completer();
  WebSocket? _socket;
  bool _ending = false;
  Timer? _guard;

  @override
  Future<void> get done => _done.future;

  Future<void> _dial(Future<void>? after) async {
    await after;
    String? rejected;
    for (var attempt = 0; !_done.isCompleted; attempt++) {
      String? token;
      try {
        token = await handshakeToken(rejected: rejected);
        if (token == null) return _fail('unauthorized');
        final socket = await connectSocket(
          socketUrl('/ws/dictation', {'project_id': _projectId}),
          token,
          timeout: _connectTimeout,
        ).timeout(_connectTimeout);
        if (_done.isCompleted) return unawaited(socket.close().catchError((_) {}));
        return _open(socket);
      } catch (e) {
        debugPrint('[dictation:live] connect failed: $e');
        if (!isTokenRefusal(e)) return _fail('stream_closed');
        if (attempt > 0) return _fail('unauthorized');
        rejected = token;
      }
    }
  }

  void _open(WebSocket socket) {
    _socket = socket..pingInterval = _ping;
    socket.listen(
      _onFrame,
      onError: (Object e) => debugPrint('[dictation:live] socket error: $e'),
      onDone: () => _fail('stream_closed'),
    );
    _waiting.forEach(socket.add);
    _waiting.clear();
    if (_ending) _sendEnd();
  }

  void _onFrame(dynamic data) {
    if (_done.isCompleted || data is! String) return;
    final Object? frame;
    try {
      frame = jsonDecode(data);
    } catch (e) {
      debugPrint('[dictation:live] frame ignored: $e');
      return;
    }
    if (frame is! Map) return;
    final text = frame['text'] is String ? frame['text'] as String : '';
    switch (frame['type']) {
      case 'ready':
        _handlers.onReady();
      case 'partial':
        _handlers.onPartial(text);
      case 'committed':
        _handlers.onCommitted(text);
      case 'error':
        _fail('${frame['code'] ?? 'upstream_error'}');
      case 'closed':
        if (_finish()) _handlers.onClosed('${frame['reason'] ?? 'ended'}');
    }
  }

  @override
  void send(Uint8List pcm) {
    if (_done.isCompleted || _ending) return;
    final socket = _socket;
    socket == null ? _waiting.add(pcm) : socket.add(pcm);
  }

  @override
  void end() {
    if (_done.isCompleted || _ending) return;
    _ending = true;
    if (_socket != null) _sendEnd();
  }

  void _sendEnd() {
    _socket?.add(jsonEncode({'type': 'end'}));
    _guard = Timer(_endGuard, () => _fail('stream_closed'));
  }

  @override
  void abandon() => _finish();

  void _fail(String code) {
    if (_finish()) _handlers.onFailed(code);
  }

  bool _finish() {
    if (_done.isCompleted) return false;
    _done.complete();
    _guard?.cancel();
    _waiting.clear();
    unawaited(_socket?.close().catchError((_) {}));
    return true;
  }
}
