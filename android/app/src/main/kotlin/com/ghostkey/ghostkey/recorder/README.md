# The dictation recorder (Android)

One continuous `AudioRecord` per session, encoded by one `MediaCodec` AAC-LC
encoder, cut into `.m4a` files at the boundaries the Dart policy asks for. The
microphone never stops between chunks: a chunk is a cut of the encoded
stream, not a recording of its own. This closes the seam the RN app has
(`../ghostkey-mobile/docs/dictation-parity-plan.md`, gap 8): 0 ms of audio
lost between chunk *N* and *N+1*.

| File | Role |
| --- | --- |
| `RecorderPlugin.kt` | The Flutter plugin: `MethodChannel ghostkey/recorder`, `EventChannel ghostkey/recorder/events`, runtime permissions. Registered from `MainActivity`. |
| `DictationService.kt` | The microphone-type foreground service that owns the session: the capture thread, metering, wake lock, notification with Stop. Singleton (`instance`). |
| `AacChunkWriter.kt` | The encoder + per-file `MediaMuxer`; `cutAt()` rotates files on an AU boundary. |
| `AudioDecoder.kt` | Decodes a finished chunk back to raw mono PCM for the Dart silence pass. Not part of the capture path. |

Dart side: `lib/dictation/recorder_channel.dart` is the only caller.

## Methods (`ghostkey/recorder`)

| Method | Arguments | Returns |
| --- | --- | --- |
| `permissions` | — | `{sdk, microphone, notifications}` |
| `requestMicrophone` | — | `bool` (RECORD_AUDIO) |
| `requestNotifications` | — | `bool` (POST_NOTIFICATIONS; always true below API 33) |
| `chunkDirectory` | — | `<cacheDir>/dictation` |
| `decodePcm` | `{path}` | `{path, sampleRate, samples}` — 16-bit mono little-endian PCM in `<path>.pcm`, for the caller to read and delete — or **null** when the audio cannot be read at all. Off the main thread, one decode at a time. |
| `start` | `{sessionId, sampleRate=16000, bitRate=64000, silenceDb=-30, minVoicedMs=300, wakeLockMs, audioSource='mic'|'voice_recognition'|'voice_communication', title, text}` | `sessionId`; the session is live once the `started` event arrives. Errors: `microphone_denied`, `service_start_refused`. |
| `cut` | — | path of the file being finished (the `chunk` event follows), or null with no session |
| `pause` | — | same as `cut`; the mic stays open, nothing is encoded until `resume` |
| `resume` | — | null |
| `stop` | — | path of the last file (the `chunk` and `stopped` events follow), or null |
| `isRunning` | — | `bool` |

`decodePcm` answers null rather than an error for a file with no audio
track, a decoder that refuses the format, a truncated file or a stall:
to the caller that is a verdict about the chunk (drop it — see
`lib/dictation/erase_silence.dart`), not a failure of the call. It decodes
the finished file rather than teeing PCM off the capture thread on purpose,
because the seam below lives on an access-unit boundary the PCM stream knows
nothing about, and a second copy cut a few milliseconds elsewhere would lose
or double a word at exactly the boundary this recorder exists to get right.

`start` must be called while the activity is visible (Android 14's rule for a
microphone service). It checks RECORD_AUDIO itself; POST_NOTIFICATIONS is
Dart's decision (see `lib/dictation/background_mode.dart`) — without it the
service still runs and records, but the OS shows no notification, so Dart
runs the session foreground-only and ends it on lock.

## Events (`ghostkey/recorder/events`), all maps with an `event` key

| `event` | Fields | When |
| --- | --- | --- |
| `started` | `sessionId, sampleRate, backgroundCapable` | AudioRecord is running. `backgroundCapable=false` means `startForeground` was refused; the session records only while visible. |
| `level` | `db` (dBFS, RMS over the window, −160 for digital silence), `elapsedMs` (audio time fed to the encoder: excludes pauses) | every 100 ms of audio |
| `pcm` | `bytes`: 16-bit mono little-endian at the session's `sampleRate` | the audio just fed to the encoder, about every 100 ms and before every cut or stop, so a chunk's audio has all been reported before its `chunk`. Live dictation streams it (`lib/dictation/live.dart`) |
| `chunk` | `index, path, startFrame, endFrame, durationMs, startMs, endMs, heardSpeech, voicedMs` | a file closed — after `cut`/`pause`/`stop`, or a native end |
| `stopped` | `reason` ∈ `client` \| `notification` \| `task_removed` \| `error` \| `restarted` \| `destroyed`, `samplesIn`, `framesOut` | the session is over; the last `chunk` event (if any) precedes it |
| `error` | `code, message` | `audio_record_unavailable`, `encoder_unavailable`, `audio_record_start_failed`, `capture_failed` |

A `stopped` whose reason is not `client` is the native side ending the
session on its own — the notification's Stop action, the app swiped from
recents — and the Dart loop treats it as an auto-stop, not as its own.

## The seam

- The capture thread reads `AudioRecord` in 20 ms blocks into a 2-second
  hardware buffer (so a late thread never overruns), feeds every block to the
  encoder, and meters RMS → dBFS per 100 ms of audio.
- The encoder emits AAC-LC access units of exactly 1024 samples. Every AU is
  a sync sample; there is no inter-frame prediction, so the AU sequence can
  be split between two MP4 files at any boundary.
- `cutAt(sample)` marks the AU index `ceil(sample / 1024)` (never behind the
  AUs already written, so a file is never empty). AUs below it go to the open
  file, the AU at it opens the next. The boundary lands within one AU
  (64 ms at 16 kHz) of the request, always after the audio asked to be kept.
- Per-file timestamps are counted (`frameInFile × 1024 / rate`), not copied
  from the encoder, so each file's timeline is its AUs end to end.
- While paused the mic keeps running (a resume has no re-arm); nothing is
  encoded except the ≤2 AUs of silence a pending cut still needs to emerge.

## What counts as speech

`silenceDb` (−30 dBFS) is the line the capture loop counts `voicedMs`
against, and it is a fixed one. Dart's is not any more: `room_meter.dart`
reads the line from the room continuously, so a fan above −30 no longer makes
every sample speech and a soft voice under it is no longer lost. The two can
therefore disagree — and where they do, this side's answer is ORed with the
Dart one (`session.dart`, `_onChunk`), never ANDed, so a stricter native
count can only ever fail to volunteer a chunk, never veto one. `heardSpeech`
matters only for a chunk the native side finished on its own (the
notification's Stop, a task removal), where Dart may not have seen the last
levels.

**Accounting.** `samplesIn` (PCM fed) and `framesOut` (AUs written) are
carried on `stopped`; every `chunk` carries `startFrame`/`endFrame`. The
Dart `SeamLedger` (`lib/dictation/seam_ledger.dart`, unit-tested) checks
`chunk[k].startFrame == chunk[k-1].endFrame` for every pair and
`framesOut × 1024 ≥ samplesIn` at the end, and logs a gap if there is one.

**Metronome test (author, on the phone).** Play a 1 s click track through a
speaker, dictate a sentence, pause 2 s (a silence cut), dictate another.
Concatenate the session's chunk files (`ffmpeg -f concat`) and count clicks:
the count must equal the wall-clock seconds, and no click may be doubled or
missing at any file boundary. Repeat with a 10-minute cap cut mid-speech; the
word across the boundary must appear once, whole, across the two transcripts.

## Not verified here

The Kotlin was written against API 24–37 without a compile (one phone, one
Gradle lock, several agents). It COMPILES as of 2026-09-12 — `flutter build
apk --debug` is clean — but nothing here has run on a device. First run: check `MediaCodec` input buffer
capacity on the device (the writer slices to it), that `c2.android.aac.encoder`
accepts 16 kHz mono at 64 kbps (the writer falls back to 44.1/48 kHz for
`AudioRecord` only; the bit rate is fixed), and that a 20 ms `read` on a
2-second buffer keeps up under lock on a Samsung.

`AudioDecoder` is newer and unproven on a device too. First build: check that
`decodePcm` on a real chunk comes back non-null with `sampleRate` 16000 and
`samples ≈ durationMs × 16`, and time it — a ten-minute cap chunk is the
worst case, and if the decode is slow enough to be felt it belongs behind the
upload rather than in front of it.
