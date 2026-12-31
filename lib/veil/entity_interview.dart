import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../access/quota_refusals.dart';
import '../server/dto/bible.dart';
import '../server/errors.dart';
import 'entity_writes.dart';

/// What the interview's page is showing: a question, the fork a guided
/// sitting ends on, or the list of rounds to pick from.
enum InterviewScreen { ask, fork, rounds }

/// One sitting of the card interview: a question at a time, each answer filed
/// onto the card verbatim by the server — where the question's `target` says,
/// echoed and never read — before the next is asked. The server is
/// stateless, so the sitting's asked labels live here; a new sitting is a new
/// instance. The desk's `useEntityInterview` and `useInterviewSitting`.
///
/// A card nobody has written on opens on the guided sitting and ends on the
/// fork; a card with words on it opens on the rounds. A course decides what
/// the questions cover: the guided sitting hands back where it stands
/// ([place]), whose cursor this echoes unread, and some of its steps are
/// controls the page draws itself ([InterviewQuestion.kind]), moved past
/// with [advance].
class EntityInterview extends ChangeNotifier {
  EntityInterview(this._ref, this.projectId, BibleEntity entity)
    : entityId = entity.id,
      fresh = entity.notes.trim().isEmpty && entity.description.trim().isEmpty,
      _hadPortrait = entity.imageItemId != null {
    _picking = !fresh;
  }

  final WidgetRef _ref;
  final String projectId;
  final String entityId;

  /// Nothing written on the card when the page opened: the guided sitting.
  final bool fresh;
  final bool _hadPortrait;

  InterviewQuestion? question;
  InterviewCourse? course;
  InterviewPlace? place;
  final List<String> _asked = [];

  /// Per question put this sitting: answered (true) or skipped (false).
  final List<bool> trail = [];
  bool busy = false;
  String? error;

  /// The portrait the sitting described is being drawn — a wait of seconds,
  /// worth saying.
  bool drawing = false;

  /// The sitting was refused for a spent count (ten a week on free): the app's
  /// quota notice explains it, so [error] stays empty.
  bool quotaRefused = false;

  bool _picking = false;
  bool _described = false;
  bool _drawAsked = false;
  bool _disposed = false;

  bool get started => question != null || _asked.isNotEmpty;
  bool get ended => course == InterviewCourse.sitting && (place?.ended ?? false);
  bool get guided => course == InterviewCourse.sitting;

  InterviewScreen get screen => _picking
      ? InterviewScreen.rounds
      : ended
      ? InterviewScreen.fork
      : InterviewScreen.ask;

  /// The guided sitting, as the page opens on a fresh card.
  Future<bool> begin() => _step('', next: true, opening: InterviewCourse.sitting);

  /// Start a round from the list. The first of a visit opens the sitting
  /// (and spends its count); later ones are the same sitting.
  Future<bool> pick(InterviewCourse round) async {
    final ok = await _step('', next: true, opening: round);
    if (ok) {
      _picking = false;
      _notify();
    }
    return ok;
  }

  /// File [answer] (a blank one is a skip) and ask the next question.
  Future<bool> next(String answer) => _step(answer, next: true);

  /// Past a step answered through a control of the page's own, saved already
  /// ([done]) or left alone.
  Future<bool> advance({required bool done}) => _step('', next: true, done: done);

  /// To the list of rounds — from the fork, or out of a round under way,
  /// filing what was typed first.
  Future<bool> toRounds(String answer) async {
    if (question != null && answer.trim().isNotEmpty && !await _step(answer, next: false)) return false;
    question = null;
    _picking = true;
    _notify();
    return true;
  }

  /// File [answer], if any, and stop — drawing the portrait when the sitting
  /// described the card (the server draws only onto one with none). False
  /// when filing failed. The server hears that the interview is over whenever
  /// it filed anything: what is drawn from the finished text starts there.
  Future<bool> finish(String answer) async {
    final draws = _described && !_drawAsked;
    if (draws) {
      drawing = !_hadPortrait;
      _notify();
    }
    final waits = answer.trim().isNotEmpty || draws;
    final ok = waits ? await _step(answer, next: false, portrait: draws, over: true) : true;
    // Everything is filed already, so leaving waits for nothing.
    if (!waits && trail.contains(true)) unawaited(_tellOver());
    drawing = false;
    _notify();
    return ok;
  }

  Future<void> _tellOver() async {
    try {
      await interviewStep(_ref, projectId, entityId, asked: _asked, next: false, over: true);
    } catch (e) {
      debugPrint('[veil:interview] the end was not told: $e');
    }
  }

  Future<bool> _step(
    String answer, {
    required bool next,
    InterviewCourse? opening,
    bool? done,
    bool portrait = false,
    bool over = false,
  }) async {
    final answering = opening == null ? question : null;
    final running = opening ?? course;
    // A course being opened starts from its own first step; one under way
    // carries on from where the server last said it stood.
    final cursor = opening == null && running == InterviewCourse.sitting ? place?.cursor : null;
    final labels = [..._asked, ?question?.label];
    busy = true;
    error = null;
    if (opening != null) course = opening;
    _notify();
    try {
      final step = await interviewStep(
        _ref,
        projectId,
        entityId,
        answering: answering,
        answer: answer,
        asked: labels,
        next: next,
        course: next ? running : null,
        cursor: next ? cursor : null,
        portrait: portrait,
        over: over,
      );
      if (step.described) _described = true;
      _asked
        ..clear()
        ..addAll(labels);
      if (question != null && opening == null) trail.add(done ?? answer.trim().isNotEmpty);
      question = step.question;
      if (next) {
        course = running;
        place = step.place;
      }
      if (step.described && next && running != null) unawaited(_drawNow(labels));
      return true;
    } catch (e) {
      if (reportQuotaRefusal(e)) {
        quotaRefused = true;
      } else {
        error = _describe(e);
      }
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Draw the portrait from the description just filed, without waiting for
  /// the sitting's end and without holding up the next question.
  Future<void> _drawNow(List<String> labels) async {
    if (_drawAsked || _hadPortrait) return;
    _drawAsked = true;
    drawing = true;
    _notify();
    try {
      await interviewStep(_ref, projectId, entityId, asked: labels, next: false, portrait: true);
    } catch (e) {
      debugPrint('[veil:interview] portrait draw failed: $e');
    } finally {
      drawing = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

String _describe(Object e) => switch (e) {
  ServerError(code: 'dossier_full') => 'The dossier is full — trim it before adding more.',
  ServerError(code: 'rate_limited') => 'Too many at once. Give it a minute.',
  ServerError(code: 'network_error') => "You're offline.",
  ServerError(code: 'plan_insufficient') => messageFor(e),
  _ => 'No question came back. Try again.',
};
