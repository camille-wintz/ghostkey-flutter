import 'json.dart';

// Mara's plots (openapi.yaml: `Plot`, `PlotCandidate`, `PlotCandidates`).
// A plot is one line of the story worked ONE way — prose, a board, or a talk.

/// How a plot is worked: `outline` (prose), `cards` (a board), `chat`.
enum PlotMode {
  outline,
  cards,
  chat;

  static PlotMode fromWire(Object? value) => switch (value) {
    'cards' => PlotMode.cards,
    'chat' => PlotMode.chat,
    _ => PlotMode.outline,
  };
}

/// What kind of thread a plot is — read for its icon and folder, nothing else.
/// The wire's own words, in the order the found list is grouped.
const List<String> plotLines = ['main', 'romance', 'mystery', 'character', 'other'];

class Plot {
  const Plot({
    required this.id,
    required this.name,
    required this.about,
    required this.line,
    required this.mode,
    required this.storyMapId,
    required this.sessionId,
    required this.candidateKey,
    required this.words,
    this.text,
  });
  final String id;

  /// The author's name for it; null on an unnamed outline or conversation.
  final String? name;
  final String about;
  final String line;
  final PlotMode mode;
  final String? storyMapId;
  final String? sessionId;

  /// The found line it was made from.
  final String? candidateKey;
  final int words;

  /// An outline's prose — only on a read of one plot.
  final String? text;

  /// Its name, else what it is.
  String get title =>
      name ??
      switch (mode) {
        PlotMode.outline => 'Outline',
        PlotMode.cards => 'Untitled board',
        PlotMode.chat => 'Conversation',
      };

  static Plot fromJson(Json json) => Plot(
    id: asString(json['id']),
    name: json['name'] as String?,
    about: asString(json['about']),
    line: asString(json['line'], 'other'),
    mode: PlotMode.fromWire(json['mode']),
    storyMapId: json['story_map_id'] as String?,
    sessionId: json['session_id'] as String?,
    candidateKey: json['candidate_key'] as String?,
    words: asInt(json['words']),
    text: json['text'] as String?,
  );
}

/// One plot line Find saw. Sent back whole — [raw] — as a `make` start's
/// `plot`, so a field this client doesn't read still reaches the server.
class PlotCandidate {
  const PlotCandidate({
    required this.key,
    required this.name,
    required this.line,
    required this.about,
    required this.raw,
  });
  final String key;
  final String name;
  final String line;
  final String about;
  final Json raw;

  static PlotCandidate fromJson(Json json) => PlotCandidate(
    key: asString(json['key']),
    name: asString(json['name']),
    line: asString(json['line'], 'other'),
    about: asString(json['about']),
    raw: json,
  );

  /// The list out of a finished `candidates` row's `result`; null when it
  /// holds none.
  static List<PlotCandidate>? listFrom(Object? result) {
    final list = result is Map ? result['candidates'] : null;
    if (list is! List) return null;
    return list.whereType<Map<String, dynamic>>().map(PlotCandidate.fromJson).toList();
  }
}
