import '../server/dto/projects.dart';

// Which series a book can go to, and what each move does. Pure: the writes are
// in series_writes.dart. The rules are the desk's (`seriesOptions.ts`) and the
// consequences the server's (`lib/series/move.ts`, `standalone.ts`); the phone
// website words them the same (`SeriesMoveConfirm.tsx`).

/// Where a book is about to go.
sealed class SeriesMove {
  const SeriesMove();
}

class IntoSeries extends SeriesMove {
  const IntoSeries(this.series);
  final Series series;
}

class StartSeries extends SeriesMove {
  const StartSeries(this.name);
  final String name;
}

class OutOfSeries extends SeriesMove {
  const OutOfSeries();
}

/// The moves on offer for the words typed so far. [current] is the series the
/// book is in; the way out of it shows only when the author named it.
List<SeriesMove> seriesMoves(List<Series> all, String typed, Series? current) {
  final query = typed.trim();
  final needle = query.toLowerCase();
  // An implicit series of one is a book nobody grouped. It is not listed, so
  // it must not block a new series of its name either: a book is born into one
  // named after itself, and the server allows it.
  final named = [
    for (final s in all)
      if (!s.implicit || s.bookCount > 1) s,
  ];
  return [
    if (needle.isEmpty && current != null && !current.implicit) const OutOfSeries(),
    for (final s in named)
      if (s.name.toLowerCase().contains(needle)) IntoSeries(s),
    if (query.isNotEmpty && !named.any((s) => s.name.trim().toLowerCase() == needle)) StartSeries(query),
  ];
}

/// The question a move is asked with: what it does, and what comes along or
/// stays behind.
({String title, String message, String action}) describeMove(
  SeriesMove move, {
  required String book,
  required Series? current,
}) {
  final left = current?.name ?? 'its series';
  final leavesOthers = (current?.bookCount ?? 0) > 1;
  const untouched = 'Chapters and drafts are untouched.';
  switch (move) {
    case OutOfSeries():
      return (
        title: 'Take $book out of $left?',
        message: leavesOthers
            ? 'It keeps a copy of the world bible as its own, without the pictures. Series notes, pictures, timelines, maps and boards stay with $left, and the other books there are untouched.'
            : 'It is the only book in $left, so the series just loses its name. The world bible, pictures and everything else stay as they are.',
        action: 'Take it out',
      );
    case StartSeries(:final name):
      return (
        title: 'Start $name with $book?',
        message: leavesOthers
            ? 'It takes a copy of the world bible along, without the pictures. Series notes, pictures, timelines, maps and boards stay with $left. $untouched'
            : 'Its world bible, series notes, pictures, timelines, maps and boards come along, and every book you add to $name shares them. $untouched',
        action: 'Start series',
      );
    case IntoSeries(:final series):
      final name = series.name;
      return (
        title: 'Move $book into $name?',
        message: !leavesOthers
            ? "Its world bible, series notes, pictures, timelines, maps and boards come along and join $name's. Where both have a filled card under the same name, both are kept, and Veil asks if they're the same. $untouched"
            // A series with no books can still hold the bible of one since
            // deleted, which nothing the phone reads can tell.
            : series.bookCount == 0
            ? 'If $name has no world bible yet, this book brings a copy of its current one, without the pictures. Series notes, pictures, timelines, maps and boards stay with $left. $untouched'
            : "Its world bible, series notes, pictures, timelines, maps and boards stay with $left. This book will use $name's instead. $untouched",
        action: 'Move',
      );
  }
}

/// [ids] with [id] put at position [to], counted from 0.
List<String> movedTo(List<String> ids, String id, int to) => [
  for (final other in ids)
    if (other != id) other,
]..insert(to, id);
