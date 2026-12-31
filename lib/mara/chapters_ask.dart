/// How planning chapters from a plan opens in the chat: the conversation's
/// title, the author's first message, and what the conversation is for (null
/// leaves it to the chat).
typedef ChaptersAsk = ({String title, String ask, String? workMode});

/// The ask for a board called [name], or for an outline ([name] null when it
/// is unnamed). A plot of the [series] plans every book, in a series
/// conversation; the wording is the desk's (`usePlanChaptersInChat`).
ChaptersAsk chaptersAsk({required bool board, required bool series, String? name}) {
  final plan = board
      ? 'my board “$name”'
      : name == null
      ? 'my outline'
      : 'my outline "$name"';
  if (series) {
    return (
      title: "The series' chapters",
      ask:
          'Plan the chapters of every book in my series from $plan. '
          "Start with the series' overall shape, then take the books one at a time.",
      workMode: 'series',
    );
  }
  return (
    title: board ? 'Chapters from the cards' : 'Chapters from the outline',
    ask: 'Plan the chapters from $plan.',
    workMode: null,
  );
}
