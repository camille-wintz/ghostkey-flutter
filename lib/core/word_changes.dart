// What a rewrite changed, word by word, so a row can set it bold.

/// A stretch of the rewritten text, and whether the original had it.
typedef WordRun = ({String text, bool changed});

final RegExp _word = RegExp(r'\S+');

/// Past this many differences the two are different texts, and marking every
/// word says nothing.
const int _maxChanges = 600;

/// [proposed] cut into runs, the words [original] does not have marked. Whole
/// words, since half a word in bold reads as a typo rather than a swap.
/// Whitespace is never marked: a new paragraph shows itself.
List<WordRun> wordChanges(String original, String proposed) {
  final before = [for (final m in _word.allMatches(original)) m[0]!];
  final matches = _word.allMatches(proposed).toList();
  final kept = _kept(before, [for (final m in matches) m[0]!]);

  final runs = <WordRun>[];
  var at = 0;
  for (var i = 0; i < matches.length; i++) {
    if (kept[i]) continue;
    // Neighbouring changes are one run, the space between them included.
    final from = matches[i].start;
    while (i + 1 < matches.length && !kept[i + 1]) {
      i++;
    }
    if (from > at) runs.add((text: proposed.substring(at, from), changed: false));
    at = matches[i].end;
    runs.add((text: proposed.substring(from, at), changed: true));
  }
  if (at < proposed.length) runs.add((text: proposed.substring(at), changed: false));
  return runs;
}

/// Which words of [b] a shortest edit from [a] keeps (Myers, O(ND)).
List<bool> _kept(List<String> a, List<String> b) {
  final kept = List.filled(b.length, false);
  final max = a.length + b.length < _maxChanges ? a.length + b.length : _maxChanges;
  final furthest = {1: 0};
  final trace = <Map<int, int>>[];
  for (var d = 0; d <= max; d++) {
    trace.add({for (var k = -d - 1; k <= d + 1; k++) k: ?furthest[k]});
    for (var k = -d; k <= d; k += 2) {
      var x = _stepsDown(furthest, k, d) ? furthest[k + 1]! : furthest[k - 1]! + 1;
      while (x < a.length && x - k < b.length && a[x] == b[x - k]) {
        x++;
      }
      furthest[k] = x;
      if (x < a.length || x - k < b.length) continue;
      // Reached the end of both: walk back, marking what was common.
      for (var step = d, kk = k; step >= 0; step--) {
        final was = trace[step];
        final down = _stepsDown(was, kk, step);
        final fromX = step == 0 ? 0 : (down ? was[kk + 1]! : was[kk - 1]! + 1);
        for (var i = fromX; i < x; i++) {
          kept[i - kk] = true;
        }
        x = down ? fromX : fromX - 1;
        kk = down ? kk + 1 : kk - 1;
      }
      return kept;
    }
  }
  return List.filled(b.length, true);
}

bool _stepsDown(Map<int, int> furthest, int k, int d) =>
    k == -d || (k != d && (furthest[k - 1] ?? -1) < (furthest[k + 1] ?? -1));
