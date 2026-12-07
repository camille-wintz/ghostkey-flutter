import 'package:flutter/foundation.dart';

import '../core/text_search.dart';
import '../server/dto/projects.dart';
import '../server/projects/api.dart';
import '../server/search/api.dart';

/// Exact finds the words typed in every chapter and note; meaning asks the
/// server's embedding index (chapters only — it holds no notes).
enum SearchMode { exact, meaning }

/// One passage to show. An exact hit splits around the matched words; a
/// meaning hit is the whole passage in [after], with nothing highlighted.
/// [target] is where the chapter opens to.
typedef SearchHit = ({String before, String match, String after, PassageTarget target});

/// The hits in one document, in the order the book has them (exact) or best
/// first (meaning).
class SearchGroup {
  SearchGroup({required this.filename, required this.label, required this.isNote, required this.matchCount});
  final String filename;
  final String label;
  final bool isNote;

  /// Matches in the whole document, which can exceed [hits].
  final int matchCount;
  final List<SearchHit> hits = [];
}

/// Apparition's Search tab: the whole book, the desk's GlobalSearch. Runs on
/// submit, never per keystroke — every exact search reads every document, and
/// every meaning search is an embedding call. Switching the mode re-runs the
/// query already on screen, so the two answers can be compared.
class BookSearch extends ChangeNotifier {
  BookSearch({required this.projectId});
  final String projectId;

  static const int _hitsPerDocument = 5;
  static const int _readsAtOnce = 4;

  SearchMode _mode = SearchMode.exact;
  SearchMode get mode => _mode;

  String _ran = '';

  /// The query the shown results answer — not necessarily what is typed.
  String get ranQuery => _ran;

  bool _running = false;
  bool get running => _running;

  Object? _error;
  Object? get error => _error;

  List<SearchGroup> _groups = const [];
  List<SearchGroup> get groups => _groups;

  int _total = 0;
  int get total => _total;

  int _run = 0;

  void setMode(SearchMode mode, ProjectFull? data) {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    if (_ran.isNotEmpty && data != null) run(_ran, data);
  }

  void clear() {
    _run++;
    _ran = '';
    _groups = const [];
    _total = 0;
    _error = null;
    _running = false;
    notifyListeners();
  }

  Future<void> run(String query, ProjectFull data) async {
    final q = query.trim();
    if (q.isEmpty) return clear();
    final run = ++_run;
    _ran = q;
    _running = true;
    _error = null;
    notifyListeners();
    try {
      final groups = _mode == SearchMode.exact ? await _exact(q, data) : await _meaning(q, data);
      if (run != _run) return;
      _groups = groups;
      _total = groups.fold(0, (sum, g) => sum + (_mode == SearchMode.exact ? g.matchCount : g.hits.length));
    } catch (e) {
      if (run != _run) return;
      _groups = const [];
      _total = 0;
      _error = e;
    }
    _running = false;
    notifyListeners();
  }

  Future<List<SearchGroup>> _exact(String query, ProjectFull data) async {
    final docs = [
      for (final d in chaptersInTree(data.chapters)) (doc: d, isNote: false),
      for (final d in data.notes) (doc: d, isNote: true),
    ];
    final found = List<SearchGroup?>.filled(docs.length, null);
    var next = 0;
    Future<void> worker() async {
      while (next < docs.length) {
        final i = next++;
        final (:doc, :isNote) = docs[i];
        final text = (await getDocument(projectId, doc.id)).content;
        final (:matches, :total) = findMatches(text, query, limit: _hitsPerDocument);
        if (total == 0) continue;
        found[i] = SearchGroup(filename: doc.filename, label: doc.label, isNote: isNote, matchCount: total)
          ..hits.addAll([
            for (final m in matches)
              (before: m.before, match: m.match, after: m.after, target: (quote: m.match, offset: m.offset)),
          ]);
      }
    }

    await Future.wait([for (var i = 0; i < _readsAtOnce; i++) worker()]);
    return found.nonNulls.toList();
  }

  Future<List<SearchGroup>> _meaning(String query, ProjectFull data) async {
    final hits = await semanticSearch(projectId, query);
    final byName = {for (final d in chaptersInTree(data.chapters)) d.filename: d};
    final groups = <SearchGroup>[];
    for (final hit in hits) {
      final passage = hit.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      // Best first, so a chapter appears once per run of neighbouring hits
      // rather than gathered: the order is the answer.
      if (groups.lastOrNull?.filename != hit.filename) {
        groups.add(
          SearchGroup(
            filename: hit.filename,
            label: byName[hit.filename]?.label ?? hit.filename.replaceAll(RegExp(r'\.md$'), ''),
            isNote: false,
            matchCount: 1,
          ),
        );
      }
      groups.last.hits.add((before: '', match: '', after: passage, target: (quote: hit.text, offset: null)));
    }
    return groups;
  }
}
