import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/apparition/nav/tree_edits.dart';
import 'package:ghostkey/server/dto/projects.dart';

DocumentSummary _doc(String id) =>
    DocumentSummary(id: id, kind: DocumentKind.chapter, filename: '$id.md', version: 1, wordCount: 0, updatedAt: '');

void main() {
  test('nextChapterFilename counts on from the chapters there are', () {
    expect(nextChapterFilename(const []), 'Chapter 1.md');
    expect(nextChapterFilename(const ['Chapter 1.md', 'The Wreck.md']), 'Chapter 3.md');
    expect(nextChapterFilename(const ['Chapter 2.md']), 'Chapter 3.md');
  });

  test('nextNoteFilename matches the desktop naming', () {
    expect(nextNoteFilename(const ['Note 1.md']), 'Note 2.md');
  });

  test('removeDocumentFromTree drops the document and keeps an emptied folder', () {
    final tree = <ChaptersListEntry>[
      _doc('a'),
      ChapterGroup(id: 'g1', name: 'Part', chapters: [_doc('b')]),
    ];
    final next = removeDocumentFromTree(tree, 'b');
    expect(next.length, 2);
    expect((next[1] as ChapterGroup).chapters, isEmpty);
    expect(chapterFilenamesInTree(removeDocumentFromTree(tree, 'a')), ['b.md']);
  });

  test('appendChapterToFolder puts the chapter last in that folder only', () {
    final tree = <ChaptersListEntry>[
      ChapterGroup(id: 'g1', name: 'Part One', chapters: [_doc('a')]),
      ChapterGroup(id: 'g2', name: 'Part Two', chapters: [_doc('b')]),
      _doc('c'),
    ];
    final next = appendChapterToFolder(tree, 'g1', _doc('n'));
    expect(chapterFilenamesInTree(next), ['a.md', 'n.md', 'b.md', 'c.md']);
    expect((next[0] as ChapterGroup).chapters.map((d) => d.id), ['a', 'n']);
  });

  test('appendChapterToFolder puts it last in the book when the folder is gone', () {
    final next = appendChapterToFolder([_doc('a')], 'gone', _doc('n'));
    expect(chapterFilenamesInTree(next), ['a.md', 'n.md']);
  });

  group('folders', () {
    final tree = <ChaptersListEntry>[
      _doc('a'),
      ChapterGroup(id: 'g1', name: 'Part One', chapters: [_doc('b'), _doc('c')]),
      _doc('d'),
    ];
    List<String> shape(List<ChaptersListEntry> t) => [
      for (final e in t)
        switch (e) {
          DocumentSummary(:final id) => id,
          ChapterGroup(:final name, :final chapters) => '$name(${chapters.map((c) => c.id).join(',')})',
        },
    ];

    test('a chapter moves last into a folder', () {
      expect(shape(moveDocumentToFolder(tree, _doc('a'), 'g1')), ['Part One(b,c,a)', 'd']);
    });

    test('a chapter moved out stands just after its folder', () {
      expect(shape(moveDocumentToFolder(tree, _doc('b'), null)), ['a', 'Part One(c)', 'b', 'd']);
    });

    test('a new folder stands where the chapter was', () {
      const folder = (id: 'g2', name: 'New');
      expect(shape(moveDocumentToNewFolder(tree, _doc('d'), folder)), ['a', 'Part One(b,c)', 'New(d)']);
      expect(shape(moveDocumentToNewFolder(tree, _doc('b'), folder)), ['a', 'Part One(c)', 'New(b)', 'd']);
    });

    test('a deleted folder leaves its chapters in its place; a renamed one keeps them', () {
      expect(shape(dissolveFolder(tree, 'g1')), ['a', 'b', 'c', 'd']);
      expect(shape(renameFolderInTree(tree, 'g1', 'Act I')), ['a', 'Act I(b,c)', 'd']);
    });
  });
}
