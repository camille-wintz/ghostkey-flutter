import 'package:flutter/widgets.dart';

import '../core/story_time.dart';
import '../server/dto/json.dart';
import '../server/dto/timelines.dart';
import '../server/errors.dart';

/// One event as it is being typed over (the desk's `usePointCardDraft`): its
/// fields, and the save each makes as it is left. Only what changed is sent.
/// What a save could not land stays typed, and [error] says why; the
/// server's answer replaces a field only while the author hasn't changed it.
class PointDraft extends ChangeNotifier {
  PointDraft(this._stored, {required this.update, required this.date})
    : title = TextEditingController(text: _stored.title),
      notes = TextEditingController(text: _stored.notes),
      when = TextEditingController(text: _said(_stored)),
      _weight = _stored.weight,
      _alsoOn = _stored.alsoOn;

  final Future<TimelinePoint> Function(TimelinePoint point, Json patch) update;
  final Future<TimelinePoint> Function(TimelinePoint point, String text) date;

  final TextEditingController title;
  final TextEditingController notes;

  /// The date as text: a date, a length, or words. Empty is no date yet.
  final TextEditingController when;

  TimelinePoint _stored;

  /// The event as the server last answered it.
  TimelinePoint get stored => _stored;

  int _weight;
  int get weight => _weight;

  List<String> _alsoOn;
  List<String> get alsoOn => _alsoOn;

  String? error;

  /// The server is working out when the typed words are.
  bool reading = false;

  /// Words the server said don't say when. Asking again would cost again and
  /// answer the same, so they wait for the author to change them.
  String? _unreadable;

  Future<void> _queue = Future.value();
  bool _disposed = false;

  static String _said(TimelinePoint p) => p.at == null ? '' : formatDate(p.at!, p.precision);

  bool get _whenChanged => when.text.trim() != _said(_stored);

  /// Whether anything typed or picked has not reached the server.
  bool get dirty => _whenChanged || _patch().isNotEmpty;

  /// What changed besides the date. A name cleared is not a change: an event
  /// keeps the one it had.
  Json _patch() {
    final name = title.text.trim();
    return {
      if (!_stored.bare && name.isNotEmpty && name != _stored.title) 'title': name,
      if (notes.text != _stored.notes) 'notes': notes.text,
      if (_weight != _stored.weight) 'weight': _weight,
      if (!_same(_alsoOn, _stored.alsoOn)) 'also_on': _alsoOn,
    };
  }

  static bool _same(List<String> a, List<String> b) => a.length == b.length && a.every(b.contains);

  Future<bool> setWeight(int value) {
    _weight = value;
    _tell();
    return save();
  }

  /// On the timeline `id` too, or off it again.
  Future<bool> toggleLane(String id) {
    _alsoOn = _alsoOn.contains(id) ? [for (final on in _alsoOn) if (on != id) on] : [..._alsoOn, id];
    _tell();
    return save();
  }

  /// Send what changed, after any save already going; true once it is all
  /// stored. The date only goes `withDate` — when its field is left — since
  /// reading half-typed words could be paid for.
  Future<bool> save({bool withDate = false}) {
    final done = _queue.then((_) => _send(withDate));
    _queue = done;
    return done;
  }

  Future<bool> _send(bool withDate) async {
    final patch = _patch();
    final text = when.text.trim();
    final dates = withDate && _whenChanged;
    if (dates && text.isEmpty) patch['at'] = null;
    if (patch.isEmpty && !dates) return true;
    error = null;
    _tell();
    try {
      if (patch.isNotEmpty) _adopt(await update(_stored, patch), sent: patch);
      if (dates && text.isNotEmpty) {
        if (text == _unreadable) throw ServerError('unreadable', 422);
        reading = true;
        _tell();
        _adopt(await date(_stored, text), read: text);
      }
      return true;
    } catch (e) {
      debugPrint('[revenant] the event was not saved: $e');
      if (e is ServerError && e.code == 'unreadable') _unreadable = text;
      error = _why(e);
      return false;
    } finally {
      reading = false;
      _tell();
    }
  }

  static String _why(Object e) => switch (e) {
    ServerError(code: 'unreadable') =>
      "That doesn't say when. Try a date, a length, or another event — “the night before the duel”.",
    ServerError(code: 'quota_exceeded') => "This week's credits are used up — type a date instead.",
    ServerError(code: 'not_found') => 'This event is no longer on the timelines.',
    _ => "That didn't save. ${messageFor(e)}",
  };

  /// Take the server's answer into every field that still says what it held
  /// before or what was `sent`; one typed in since keeps the author's words.
  /// `read` is the text that was dated, now said back as the date it became.
  void _adopt(TimelinePoint next, {Json sent = const {}, String? read}) {
    final was = _stored;
    _stored = next;
    if (_disposed) return;
    final name = title.text.trim(), said = when.text.trim();
    if (name == was.title || name == sent['title']) title.text = next.title;
    if (notes.text == was.notes || notes.text == sent['notes']) notes.text = next.notes;
    if (said == _said(was) || said == read) when.text = _said(next);
    if (_weight == was.weight || _weight == sent['weight']) _weight = next.weight;
    if (_same(_alsoOn, was.alsoOn) || identical(_alsoOn, sent['also_on'])) _alsoOn = next.alsoOn;
  }

  /// Say why something outside the fields (taking it off) did not go.
  void fail(Object e) {
    error = _why(e);
    _tell();
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    title.dispose();
    notes.dispose();
    when.dispose();
    super.dispose();
  }
}
