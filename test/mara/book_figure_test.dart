import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/mara/book.dart';

void main() {
  test('the figure line names parts only when there are several, and words only when planned', () {
    expect(bookFigureLine((chapters: 1, parts: 0, plannedWords: 0)), 'chapter');
    expect(bookFigureLine((chapters: 18, parts: 1, plannedWords: 0)), 'chapters');
    expect(bookFigureLine((chapters: 18, parts: 3, plannedWords: 64000)), 'chapters in 3 parts, 64 000 words planned');
  });

  test('an empty book reads as nothing planned', () {
    expect(bookFigure(const []), (chapters: 0, parts: 0, plannedWords: 0));
  });
}
