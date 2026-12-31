import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/series/moves.dart';
import 'package:ghostkey/server/dto/projects.dart';

Series _series(String name, {int books = 1, bool implicit = false}) =>
    Series(id: name, name: name, implicit: implicit, sortIndex: 0, bookCount: books);

List<String> _names(List<SeriesMove> moves) => [
  for (final m in moves)
    switch (m) {
      OutOfSeries() => 'out',
      IntoSeries(:final series) => series.name,
      StartSeries(:final name) => '+$name',
    },
];

void main() {
  group('what a book can be moved to', () {
    final tides = _series('Tides', books: 2);
    final own = _series('Moonfall', implicit: true);
    final all = [tides, _series('Embers'), own];

    test('a book on its own sees the named series and no way out', () {
      expect(_names(seriesMoves(all, '', own)), ['Tides', 'Embers']);
    });

    test('a book in a series can leave it, until a name is typed', () {
      expect(_names(seriesMoves(all, '', tides)), ['out', 'Tides', 'Embers']);
      expect(_names(seriesMoves(all, ' emb ', tides)), ['Embers', '+emb']);
    });

    test('a name in use is not offered again, a hidden one is', () {
      expect(_names(seriesMoves(all, 'embers', tides)), ['Embers']);
      expect(_names(seriesMoves(all, 'Moonfall', own)), ['+Moonfall']);
    });
  });

  group('what a move is said to do', () {
    String message(SeriesMove move, Series current) => describeMove(move, book: 'Moonfall', current: current).message;
    final alone = _series('Moonfall', implicit: true);
    final shared = _series('Tides', books: 3);

    test('a book alone in its series brings everything along', () {
      expect(message(IntoSeries(_series('Embers')), alone), contains("come along and join Embers's"));
      expect(message(const StartSeries('Embers'), alone), contains('come along, and every book'));
    });

    test('a book leaving others behind leaves the world bible with them', () {
      expect(message(IntoSeries(_series('Embers')), shared), contains("stay with Tides. This book will use Embers's"));
      expect(message(const StartSeries('Embers'), shared), contains('takes a copy'));
      expect(message(IntoSeries(_series('Embers', books: 0)), shared), contains('If Embers has no world bible yet'));
    });

    test('taking a book out keeps a copy, or only drops the name', () {
      expect(message(const OutOfSeries(), shared), contains('keeps a copy'));
      expect(message(const OutOfSeries(), _series('Tides')), contains('just loses its name'));
    });
  });

  test('a book put at a place moves the rest around it', () {
    expect(movedTo(['a', 'b', 'c'], 'a', 2), ['b', 'c', 'a']);
    expect(movedTo(['a', 'b', 'c'], 'c', 0), ['c', 'a', 'b']);
  });
}
