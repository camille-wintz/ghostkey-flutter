import 'package:flutter/foundation.dart';

import '../server/dto/bible.dart';
import '../server/errors.dart';

/// A world-bible card in a glance beside a chapter — the desk's
/// `useEntityBrief`. What is stored shows at once, and what was never read is
/// read by itself; after that the model is asked again only by [refresh], or
/// when the card's own text has changed ([reread]).
class EntityBriefState extends ChangeNotifier {
  EntityBriefState({required this.read, required this.write});

  /// The stored brief; no model call.
  final Future<EntityBrief> Function() read;

  /// Reads what is missing, or with `refresh` all of it again.
  final Future<EntityBrief> Function({required bool refresh}) write;

  EntityBrief? brief;

  /// The model is reading the book for it.
  bool reading = false;
  bool failed = false;

  /// The open page is a note or matter around the story, so there is no
  /// "before it" to read: no brief, and nothing went wrong.
  bool outside = false;

  bool _alive = true;
  int _run = 0;

  Future<void> open() => _go((run) async {
    final stored = await read();
    if (!_current(run)) return;
    brief = stored;
    reading = stored.unread;
    notifyListeners();
    if (stored.unread) {
      final written = await write(refresh: false);
      if (_current(run)) brief = written;
    }
  });

  /// The dossier was filled or edited while the card is open.
  Future<void> reread() => open();

  Future<void> refresh() => _go((run) async {
    reading = true;
    notifyListeners();
    final written = await write(refresh: true);
    if (_current(run)) brief = written;
  });

  bool _current(int run) => _alive && run == _run;

  Future<void> _go(Future<void> Function(int run) work) async {
    final run = ++_run;
    failed = false;
    try {
      await work(run);
    } catch (e) {
      if (!_current(run)) return;
      outside = e is ServerError && e.code == 'not_found';
      failed = !outside;
    }
    if (!_current(run)) return;
    reading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }
}
