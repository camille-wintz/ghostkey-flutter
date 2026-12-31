import '../core/words.dart';
import '../server/dto/plan.dart';
import '../server/dto/plots.dart';

// What a plot's card in Mara's list draws and says: pure, no Flutter. A board
// is its beats strung on its structure's own curve, whose heights are the
// server's (`TemplateBeat.rise`). The web's mirror is mara/plotShape.ts.

/// The gap between two sections, in beats.
const double _sectionGap = 0.8;

/// `at` counts beats from the left, gaps included; `rise` is 0 low to 1 high;
/// `open` has nothing written in it yet.
typedef PlotBeat = ({double at, double rise, bool open});

class PlotShape {
  const PlotShape({required this.beats, required this.length, required this.turn});

  /// No beats to draw: an outline, a conversation, a board with no card yet.
  static const empty = PlotShape(beats: [], length: 0, turn: 0);

  final List<PlotBeat> beats;

  /// How long the string is, in the same measure as a beat's `at`.
  final double length;

  /// The beat the moon stands behind.
  final int turn;

  int get open => beats.where((b) => b.open).length;
}

PlotShape plotShape(StoryMap board, StoryTemplate? structure) {
  final known = {
    for (final node in structure?.nodes ?? const <TemplateNode>[])
      for (final beat in node.beats) beat.key: beat,
  };
  final cards = <StoryCard>[];
  final places = <double>[];
  var end = 0.0;
  var parted = false;
  for (final card in board.cards) {
    if (card.isLabel) {
      parted = cards.isNotEmpty;
      continue;
    }
    if (parted) end += _sectionGap;
    parted = false;
    cards.add(card);
    places.add(end + 0.5);
    end += 1;
  }
  if (cards.isEmpty) return PlotShape.empty;

  final rises = _filledIn([for (final card in cards) known[card.key]?.rise]);
  // A series lays its section down once a book: the last book's turn is the
  // series'. With no structure to say, a plot is on its way to its end.
  final turn = cards.lastIndexWhere((card) => known[card.key]?.turn ?? false);
  return PlotShape(
    beats: [
      for (final (i, card) in cards.indexed) (at: places[i], rise: rises[i], open: card.description.trim().isEmpty),
    ],
    length: end,
    turn: turn < 0 ? cards.length - 1 : turn,
  );
}

/// A height for every beat: one the author added stands on the line between
/// its neighbours, and with no structure the whole string is level.
List<double> _filledIn(List<double?> rises) {
  final given = [
    for (final (i, rise) in rises.indexed)
      if (rise != null) (i: i, rise: rise),
  ];
  if (given.isEmpty) return List.filled(rises.length, 0.5);
  return [
    for (final (i, rise) in rises.indexed)
      rise ??
          () {
            final before = given.where((g) => g.i < i).lastOrNull;
            final after = given.where((g) => g.i > i).firstOrNull;
            if (before == null) return after!.rise;
            if (after == null) return before.rise;
            return before.rise + (after.rise - before.rise) * (i - before.i) / (after.i - before.i);
          }(),
  ];
}

/// The line under a plot's name: how it is worked, and how much there is.
String plotFact(Plot plot, {StoryMap? board, StoryTemplate? structure, required PlotShape shape}) {
  switch (plot.mode) {
    case PlotMode.outline:
      return plot.words == 0 ? 'Outline' : 'Outline, ${formatWords(plot.words)} ${plot.words == 1 ? 'word' : 'words'}';
    case PlotMode.chat:
      return 'Conversation';
    case PlotMode.cards:
      // Still on its way, or on a structure the catalog no longer has.
      if (board == null || (board.templateId != null && structure == null)) return 'Cards';
      final holds = plot.found ? 'read from your book' : plural(shape.beats.length, 'beat');
      return '${structure?.name ?? 'Your own shape'}, $holds';
  }
}
