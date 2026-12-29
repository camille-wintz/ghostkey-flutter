import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../access/quota_refusals.dart';
import '../media/photo.dart';
import '../server/dto/maps.dart';
import '../server/errors.dart';
import '../server/maps/api.dart';
import '../server/media/api.dart';
import '../server/providers.dart';
import 'maps.dart';

/// Where a new map is in its making. [places] reads the book's places first,
/// so the book's way has progress to show; [checking] is a sketch being
/// looked over; [review] waits on the author's answers; [drawing] is the draw.
enum NewMapPhase { start, places, checking, review, drawing }

enum NewMapFrom { book, sketch }

class NewMapState {
  const NewMapState({
    this.phase = NewMapPhase.start,
    this.from = NewMapFrom.sketch,
    this.check,
    this.photo,
    this.failure,
    this.made,
  });
  final NewMapPhase phase;
  final NewMapFrom from;

  /// The sketch looked over, while it is reviewed.
  final MapSketchCheck? check;

  /// The photo as taken, shown on the review turned as the check turned it.
  final Uint8List? photo;

  /// Why the last step did not go, in the author's words.
  final String? failure;

  /// The map once it exists: drawn, or (from the book) waiting on its
  /// conversation's questions.
  final MapDetail? made;

  bool get busy => phase == NewMapPhase.places || phase == NewMapPhase.checking || phase == NewMapPhase.drawing;
}

/// A new map, from the book or from a photo of the author's sketch: the
/// desk's new-map page and sketch review, for the phone. Checking and drawing
/// spend credits; a refusal for want of them is the app's notice, not a line
/// here.
class NewMapFlow extends Notifier<NewMapState> {
  NewMapFlow(this.projectId);
  final String projectId;

  @override
  NewMapState build() => const NewMapState();

  /// Take or pick a photo of the sketch, put it in the library and have it
  /// looked over for a map called [name].
  Future<void> sketch(PhotoSource source, String name) async {
    final PickedPhoto? photo;
    try {
      photo = await pickPhoto(source);
    } on PhotoUnreadable {
      state = const NewMapState(failure: PhotoUnreadable.message);
      return;
    }
    if (photo == null || !ref.mounted) return;
    state = NewMapState(phase: NewMapPhase.checking, photo: photo.bytes);
    try {
      final item = await uploadMedia(projectId, photo.bytes, filename: photo.filename);
      final check = await checkSketch(projectId, item.id, name);
      if (!ref.mounted) return;
      state = NewMapState(phase: NewMapPhase.review, check: check, photo: photo.bytes);
    } catch (e) {
      _fail(e);
    }
  }

  /// Draw the reviewed sketch: [keep] it as drawn or have it redrawn, with
  /// the missing places the author placed. A finished map is redrawn with the
  /// [changes] the author listed.
  Future<void> drawSketch(
    String name, {
    required bool keep,
    required Map<String, String> wheres,
    String changes = '',
  }) async {
    final check = state.check;
    if (check == null) return;
    final additions = [
      for (final m in check.missing)
        if ((wheres[m.name] ?? '').trim() case final where when where.isNotEmpty) (name: m.name, where: where),
    ];
    await _draw(
      NewMapFrom.sketch,
      () => createMapFromSketch(projectId, name, (
        sketchItemId: check.sketchItemId,
        keep: keep,
        additions: additions,
        changes: changes.trim(),
      )),
    );
  }

  /// Draw from the book: its places read first (the press that spends), then
  /// the map made — undrawn when the books leave geography open.
  Future<void> fromBook(String name) async {
    state = const NewMapState(phase: NewMapPhase.places, from: NewMapFrom.book);
    final run = placeIndexRunProvider(projectId);
    // Not the whole run: once the places are saved it goes on to who is
    // where, which no map waits for.
    final reading = ref.read(run.notifier);
    unawaited(reading.read());
    await reading.untilReady();
    if (!ref.mounted) return;
    if (ref.read(run).error case final error?) {
      state = NewMapState(failure: error);
      return;
    }
    await _draw(NewMapFrom.book, () => createMapFromBook(projectId, name));
  }

  /// Back to the start from the review: the sketch is not used.
  void leaveReview() => state = const NewMapState();

  Future<void> _draw(NewMapFrom from, Future<MapDetail> Function() make) async {
    state = NewMapState(phase: NewMapPhase.drawing, from: from, photo: state.photo);
    try {
      final map = await make();
      if (!ref.mounted) return;
      ref.invalidate(mapsProvider(projectId));
      ref.invalidate(quotaProvider);
      state = NewMapState(phase: NewMapPhase.drawing, from: from, made: map);
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object e) {
    if (!ref.mounted) return;
    ref.invalidate(quotaProvider);
    state = NewMapState(failure: reportQuotaRefusal(e) ? null : messageFor(e));
  }
}

final newMapProvider = NotifierProvider.autoDispose.family<NewMapFlow, NewMapState, String>(NewMapFlow.new);
