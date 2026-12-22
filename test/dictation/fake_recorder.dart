import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:ghostkey/dictation/recorder_channel.dart';

/// The native recorder's contract (android/…/recorder/README.md) over audio a
/// test feeds it: one continuous take, files cut out of it on request.
class FakeRecorder implements NativeRecorder {
  FakeRecorder(this.dir, {this.sampleRate = 16000});
  final Directory dir;
  final int sampleRate;
  final _out = StreamController<RecorderEvent>.broadcast(sync: true);
  final _chunk = BytesBuilder();
  int _index = 0;
  int _samples = 0;
  int _frames = 0;
  bool running = false;
  bool paused = false;

  @override
  Stream<RecorderEvent> get events => _out.stream;

  /// 100 ms of audio, as the capture thread reports it.
  void feed(Uint8List pcm) {
    if (!running || paused) return;
    _chunk.add(pcm);
    _samples += pcm.length ~/ 2;
    var sum = 0.0;
    final s = Int16List.view(Uint8List.fromList(pcm).buffer);
    for (final v in s) {
      sum += v * v;
    }
    final rms = sqrt(sum / max(1, s.length));
    _out.add(RecorderPcm(pcm));
    _out.add(
      RecorderLevel(db: rms < 1 ? -160 : 20 * log(rms / 32768) / ln10, elapsedMs: _samples * 1000 ~/ sampleRate),
    );
  }

  String? _close() {
    if (_chunk.isEmpty) return null;
    final bytes = _chunk.takeBytes();
    final path = '${dir.path}/chunk-${_index++}.m4a';
    File(path).writeAsBytesSync(bytes);
    final from = _frames;
    _frames += bytes.length ~/ 2048;
    // After the call's own answer, as the native side posts it.
    Timer.run(
      () => _out.add(
        RecorderChunk(
          index: _index - 1,
          path: path,
          startFrame: from,
          endFrame: _frames,
          durationMs: bytes.length ~/ 32,
          heardSpeech: true,
          voicedMs: 1000,
        ),
      ),
    );
    return path;
  }

  @override
  Future<String> start(RecorderOptions options) async {
    running = true;
    paused = false;
    scheduleMicrotask(
      () => _out.add(RecorderStarted(sessionId: options.sessionId, sampleRate: sampleRate, backgroundCapable: true)),
    );
    return options.sessionId;
  }

  @override
  Future<String?> cut() async => _close();

  @override
  Future<String?> pause() async {
    paused = true;
    return _close();
  }

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<String?> stop() async => endAs(NativeStopReason.client);

  String? endAs(NativeStopReason reason) {
    running = false;
    final path = _close();
    Timer.run(() => _out.add(RecorderStopped(reason: reason, samplesIn: _samples, framesOut: _frames)));
    return path;
  }

  @override
  Future<DecodedPcm?> decodePcm(String path) async {
    final out = await File(path).copy('$path.pcm');
    return DecodedPcm(path: out.path, sampleRate: sampleRate, samples: await out.length() ~/ 2);
  }

  @override
  Future<RecorderPermissions> permissions() async =>
      const RecorderPermissions(sdk: 30, microphone: true, notifications: true);
  @override
  Future<bool> requestMicrophone() async => true;
  @override
  Future<bool> requestNotifications() async => true;
  @override
  Future<String> chunkDirectory() async => dir.path;
  @override
  Future<bool> isRunning() async => running;
}
