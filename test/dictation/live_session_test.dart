import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/dictation/chunk_audio.dart';
import 'package:ghostkey/dictation/live.dart';
import 'package:ghostkey/dictation/recorder_channel.dart';
import 'package:ghostkey/dictation/session.dart';
import 'package:ghostkey/dictation/transcribe.dart';
import 'package:ghostkey/server/errors.dart';

import 'fake_recorder.dart';

class FakeLive implements LiveDictation {
  FakeLive(this.h, this.after);
  final LiveHandlers h;
  final Future<void>? after;
  int bytes = 0;
  bool ended = false;
  bool abandoned = false;
  final _done = Completer<void>();

  @override
  void send(Uint8List pcm) => bytes += pcm.length;
  @override
  void end() => ended = true;
  @override
  void abandon() {
    abandoned = true;
    _done.complete();
  }

  @override
  Future<void> get done => _done.future;

  void close([String reason = 'ended']) {
    _done.complete();
    h.onClosed(reason);
  }

  void fail([String code = 'upstream_error']) {
    _done.complete();
    h.onFailed(code);
  }
}

final _random = Random(1);

Uint8List _noise(int ms, double level) =>
    Int16List.fromList([
      for (var i = 0; i < ms * 16; i++) ((_random.nextDouble() * 2 - 1) * level * 32767).round(),
    ]).buffer.asUint8List();

/// 100 ms of a voice: a pitch and its overtones, swelling and falling. The
/// silence pass drops anything without a pitch (voicing.dart).
Uint8List _syllable() => Int16List.fromList([
  for (var i = 0; i < 1600; i++)
    (pow(sin(i / 1600 * pi), 2) *
            6000 *
            (sin(i * 2 * pi * 140 / 16000) + 0.5 * sin(i * 2 * pi * 280 / 16000) + 0.3 * sin(i * 2 * pi * 420 / 16000)))
        .round(),
]).buffer.asUint8List();

Future<void> _turn() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late FakeRecorder mic;
  late List<FakeLive> lives;
  late List<String> landed;
  late List<int> sent;
  late List<ServerError> refused;
  late int settled;
  late int spent;
  late Future<Transcript> Function() answer;
  late DictationSession s;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('dictation');
    mic = FakeRecorder(dir);
    lives = [];
    landed = [];
    sent = [];
    refused = [];
    settled = 0;
    spent = 0;
    answer = () async => Transcript(text: 'chunk ${sent.length}');
    s = DictationSession(
      projectId: 'p',
      onTranscript: landed.add,
      previousText: () => '',
      onSettled: () => settled++,
      onQuotaSpent: () => spent++,
      onRefused: refused.add,
      recorder: mic,
      openLive: (_, h, {after}) {
        lives.add(FakeLive(h, after));
        return lives.last;
      },
      transcribe: (ChunkPayload audio, {projectId, previous}) {
        sent.add(audio.bytes.length);
        return answer();
      },
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void speak(int ms) {
    for (var t = 0; t < ms; t += 100) {
      mic.feed(_syllable());
    }
  }

  Future<void> hush([int ms = 1500]) async {
    for (var t = 0; t < ms; t += 100) {
      mic.feed(_noise(100, 0.0005));
      await _turn();
    }
  }

  test('live words land, and no chunk is ever sent', () async {
    await s.start();
    speak(2000);
    lives.single.h.onPartial('I followed');
    expect(s.partial, 'I followed');
    await hush();
    lives.single.h.onCommitted('I followed Anaïs.');
    lives.single.h.onCommitted('\n\n');
    expect(s.partial, '');
    final stopping = s.stop();
    final drained = s.drained;
    await stopping;
    expect(lives.single.ended, isTrue);
    expect(s.isProcessing, isTrue);
    expect(settled, 0);
    lives.single.h.onCommitted('The end.');
    lives.single.close();
    await drained;
    expect(landed, ['I followed Anaïs.', '\n\n', 'The end.']);
    expect(sent, isEmpty);
    expect(settled, 1);
    expect(lives.single.bytes, 3500 * 32);
    expect(dir.listSync(), isEmpty);
  });

  test('a failure mid-sentence sends everything unanswered once, at the next silence', () async {
    await s.start();
    speak(2000);
    lives.single.h.onCommitted('First.');
    speak(1000);
    lives.single.h.onPartial('grab my');
    lives.single.fail();
    speak(1000);
    expect(sent, isEmpty);
    expect(s.partial, 'grab my');
    await hush();
    expect(sent, hasLength(1));
    expect(sent.single, greaterThan(2000 * 32));
    expect(landed, ['First.', 'chunk 1']);
    expect(s.partial, '');
    speak(1000);
    await hush();
    await s.stop();
    await s.drained;
    expect(landed, ['First.', 'chunk 1', 'chunk 2']);
    expect(lives, hasLength(1));
  });

  test('what live had heard lands when the chunk brings nothing back', () async {
    answer = () async => throw ServerError('payload_too_large', 413);
    await s.start();
    speak(1000);
    lives.single.h.onPartial('grab my');
    lives.single.fail();
    await s.stop();
    await s.drained;
    expect(landed, ['grab my']);
    expect(s.notice, isNotNull);
  });

  test('a failure after Done still sends the audio, before drained resolves', () async {
    await s.start();
    speak(1000);
    await s.stop();
    final drained = s.drained;
    lives.single.fail('stream_closed');
    await drained;
    expect(landed, ['chunk 1']);
    expect(settled, 1);
  });

  test('play waits for the pause before it, and goes to chunks with it if it fails', () async {
    await s.start();
    speak(1000);
    await s.pause();
    await s.resume();
    expect(lives, hasLength(2));
    expect(lives[1].after, isNotNull);
    speak(1000);
    lives[0].fail();
    expect(lives[1].abandoned, isTrue);
    await hush();
    expect(landed, ['chunk 1', 'chunk 2']);
  });

  test('credits running out ends the take without sending chunks', () async {
    s.meterQuota(1);
    await s.start();
    speak(3000);
    expect(s.isRecording, isTrue, reason: 'live is not metered on the clock');
    lives.single.h.onPartial('last words');
    lives.single.fail('quota_exceeded');
    await s.drained;
    await _turn();
    expect(landed, ['last words']);
    expect(sent, isEmpty);
    expect(spent, 1);
  });

  test('the notification\'s Stop flushes live', () async {
    await s.start();
    speak(1000);
    mic.endAs(NativeStopReason.notification);
    await _turn();
    expect(lives.single.ended, isTrue);
    expect(s.notice, isNotNull);
    expect(sent, isEmpty);
  });

  test('the notification\'s Stop after a failure still sends the audio', () async {
    await s.start();
    speak(1000);
    lives.single.fail();
    mic.endAs(NativeStopReason.notification);
    await _turn();
    await s.drained;
    expect(landed, ['chunk 1']);
  });

  test('a phone that cannot record at 16 kHz keeps to chunks', () async {
    mic = FakeRecorder(dir, sampleRate: 48000);
    s = DictationSession(
      projectId: 'p',
      onTranscript: landed.add,
      previousText: () => '',
      recorder: mic,
      openLive: (_, _, {after}) => fail('opened live'),
      transcribe: (audio, {projectId, previous}) async => const Transcript(text: 'x'),
    );
    await s.start();
    expect(s.isLive, isFalse);
  });
}
