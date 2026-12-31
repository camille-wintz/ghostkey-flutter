import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/chapter_search.dart';
import 'package:ghostkey/screens/apparition/nav/nav_extents.dart';
import 'package:ghostkey/server/dto/projects.dart';

DocumentSummary _doc(String id) =>
    DocumentSummary(id: id, kind: DocumentKind.chapter, filename: '$id.md', version: 1, wordCount: 0, updatedAt: '');

void main() {
  final tree = <ChaptersListEntry>[
    _doc('one'),
    ChapterGroup(id: 'g', name: 'Part', chapters: [_doc('two'), _doc('three')]),
    _doc('four'),
  ];

  test('rows stand where their heights and the gaps around a folder put them', () {
    // one, Part, two (open), three, foot, four
    final nav = NavRows(filterChapterTree(tree, '', (_) => false), active: 'two.md');
    expect(nav.offsets, [0, 44, 112, 192, 236, 292, 336]);
    expect([for (var i = 0; i < 6; i++) nav.endsFolder(i)], [false, false, false, false, true, false]);
  });

  test('a folded folder and a partial one end on their last row', () {
    final folded = NavRows(filterChapterTree(tree, '', (_) => true), active: null);
    expect(folded.endsFolder(1), isTrue);
    expect(folded.offsets, [0, 44, 120, 164]);
    final partial = NavRows(filterChapterTree(tree, 'o', (_) => true), active: null);
    expect(partial.endsFolder(2), isTrue);
  });

  test('a heading is pinned while its rows are in view, then pushed off by its end', () {
    final nav = NavRows(filterChapterTree(tree, '', (_) => false), active: null);
    // Heading at 52, the foot ends at 248.
    expect(nav.pinnedAt(52), isNull);
    expect(nav.pinnedAt(100), (index: 1, push: 0.0));
    expect(nav.pinnedAt(208), (index: 1, push: 20.0));
    expect(nav.pinnedAt(250), isNull);
  });
}
