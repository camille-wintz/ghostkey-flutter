import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/projects.dart';
import 'package:ghostkey/veil/chapter_runs.dart';

DocumentSummary _chapter(int n) => DocumentSummary(
  id: 'c$n',
  kind: DocumentKind.chapter,
  filename: 'Chapter $n.md',
  version: 1,
  wordCount: 0,
  updatedAt: '',
);

void main() {
  final book = [for (var n = 1; n <= 20; n++) _chapter(n)];

  test('unbroken stretches become runs, numbered in reading order', () {
    final r = chapterRuns(book, ['Chapter 1.md', 'Chapter 2.md', 'Chapter 3.md', 'Chapter 5.md']);
    expect(r.total, 20);
    expect(r.appearing, 4);
    expect(r.runs.map((x) => x.range), ['1–3', '5']);
    expect(r.runs.first.name, 'Chapter 1 → Chapter 3');
    expect(r.runs.last.name, 'Chapter 5');
    expect(r.runs.map((x) => x.length), [3, 1]);
  });

  test('a gap is said only from five chapters away', () {
    final r = chapterRuns(book, ['Chapter 1.md', 'Chapter 5.md', 'Chapter 11.md']);
    expect(r.runs.map((x) => x.awayBefore), [0, 0, 5]);
  });

  test('files the book does not hold are left out', () {
    final r = chapterRuns(book, ['Elsewhere.md']);
    expect(r.runs, isEmpty);
    expect(r.appearing, 0);
  });
}
