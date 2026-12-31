import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/chapter_numbers.dart';
import 'package:ghostkey/server/dto/projects.dart';

DocumentSummary _doc(String id, {String? name, String? element}) => DocumentSummary(
  id: id,
  kind: DocumentKind.chapter,
  filename: '${name ?? id}.md',
  version: 1,
  wordCount: 0,
  updatedAt: '',
  element: element,
);

void main() {
  test('counts chapters in reading order, across folders, skipping elements', () {
    final tree = <ChaptersListEntry>[
      _doc('dedication', element: 'dedication'),
      _doc('one'),
      ChapterGroup(
        id: 'g2',
        name: 'Part two',
        chapters: [
          _doc('part', element: 'part_title'),
          _doc('two'),
        ],
      ),
      _doc('three'),
    ];
    final heads = chapterHeads(tree);
    expect(heads['dedication']!.number, isNull);
    expect([heads['one']!.number, heads['two']!.number, heads['three']!.number], [1, 2, 3]);
    expect(heads['part']!.number, isNull);
    expect(heads['two']!.title, 'two');
  });

  test('titles that carry their own numbers are the numbering', () {
    final heads = chapterHeads([
      _doc('d', name: 'Dedication'),
      _doc('p', name: 'Prologue'),
      _doc('c1', name: 'Chapter 1: The Bonding Ceremony'),
      _doc('c2', name: '2. Flesh'),
      _doc('c12', name: 'Chapitre 12'),
    ]);
    expect(heads['d'], (number: null, title: 'Dedication'));
    expect(heads['p'], (number: null, title: 'Prologue'));
    expect(heads['c1'], (number: 1, title: 'The Bonding Ceremony'));
    expect(heads['c2'], (number: 2, title: 'Flesh'));
    expect(heads['c12'], (number: 12, title: 'Chapitre 12'));
  });

  test('one chapter still under its default name leaves a counted book counted', () {
    final heads = chapterHeads([_doc('a', name: 'Landfall'), _doc('b', name: 'Chapter 2'), _doc('c', name: 'Tide')]);
    expect([heads['a']!.number, heads['b']!.number, heads['c']!.number], [1, 2, 3]);
    expect(isUntitledChapter('Chapter 2'), isTrue);
    expect(isUntitledChapter('chapter-49'), isTrue);
    expect(isUntitledChapter('Chapter 2: Tide'), isFalse);
  });

  test('a prologue before default names keeps their own numbers', () {
    final heads = chapterHeads([_doc('p', name: 'Prologue'), _doc('c1', name: 'Chapter 1')]);
    expect(heads['p']!.number, isNull);
    expect(heads['c1']!.number, 1);
  });
}
