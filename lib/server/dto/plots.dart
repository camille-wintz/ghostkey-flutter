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

/// What kind of thread a plot Find saw is — read for its icon and folder,
/// nothing else. The wire's own words, in the order the found list is grouped.
/// A made plot may also be of line `series` ([Plot.isSeries]).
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
    this.found = false,
    this.entityId,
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

  /// The bible card it follows: a character's arc, shown on their page.
  final String? entityId;
  final int words;

  /// Mara read it off the book, rather than the author starting it.
  final bool found;

  /// An outline's prose — only on a read of one plot.
  final String? text;

  /// The plot of the book's whole series, a section a book.
  bool get isSeries => line == 'series';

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
    entityId: json['entity_id'] as String?,
    words: asInt(json['words']),
    found: json['source'] == 'found',
    text: json['text'] as String?,
  );
}

/// GET /plots/{plotId}/paragraphs: one paragraph of an outline, under the
/// title the server wrote for it.
class OutlineParagraph {
  const OutlineParagraph({required this.text, required this.title, required this.heading});

  /// Empty on a section heading.
  final String text;

  /// Null when no title could be written.
  final String? title;

  /// A section heading, which titles the paragraphs under it.
  final bool heading;

  static OutlineParagraph fromJson(Json json) =>
      OutlineParagraph(text: asString(json['text']), title: json['title'] as String?, heading: asBool(json['heading']));
}

/// GET /plots/series: what the book's series gives a series plot to start from.
class SeriesPlotStart {
  const SeriesPlotStart({required this.books, required this.readable});

  /// Books in the series.
  final int books;

  /// Books with prose, or an outline of the author's, to read.
  final int readable;

  static SeriesPlotStart fromJson(Json json) =>
      SeriesPlotStart(books: asInt(json['books']), readable: asInt(json['readable']));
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
