import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/wisp.dart';
import 'package:ghostkey/wisp/critique.dart';

CritiqueSection _section(String focus, List<String> statuses) => CritiqueSection.fromJson({
  'focus': focus,
  'reading': '',
  'checks': [for (final s in statuses) {'label': s, 'finding': '', 'status': s}],
  'suggestions': <String>[],
});

void main() {
  test('a section reads as the average of its checks, and fits with none', () {
    expect(_section('pov', ['fits', 'flag', 'consider']).state, CheckStatus.consider);
    expect(_section('pov', ['fits', 'fits', 'fits', 'flag']).state, CheckStatus.fits);
    expect(_section('pov', ['flag', 'flag', 'consider']).state, CheckStatus.flag);
    expect(_section('pov', []).state, CheckStatus.fits);
  });

  test('a tie between two states goes to the milder one', () {
    expect(_section('pov', ['fits', 'consider']).state, CheckStatus.fits);
    expect(_section('pov', ['consider', 'flag']).state, CheckStatus.consider);
  });

  test('a section with a flag never counts as everything fitting', () {
    expect(_section('pov', ['fits', 'fits', 'fits', 'flag']).everythingFits, isFalse);
    expect(_section('pov', ['fits', 'fits']).everythingFits, isTrue);
    expect(_section('pov', []).everythingFits, isTrue);
  });

  test('sections order problems first, keeping the server order within each', () {
    final ordered = orderSections([
      _section('a', ['fits']),
      _section('b', ['consider']),
      _section('c', ['flag']),
      _section('d', ['consider']),
    ]);
    expect(ordered.map((s) => s.focus), ['c', 'b', 'd', 'a']);
  });

  test('nearby chapters centre on the pick and stay inside the book', () {
    expect(nearbyChapters(6, 32), [4, 5, 6, 7]);
    expect(nearbyChapters(0, 32), [0, 1, 2, 3]);
    expect(nearbyChapters(31, 32), [28, 29, 30, 31]);
    expect(nearbyChapters(1, 3), [0, 1, 2]);
    expect(nearbyChapters(0, 0), isEmpty);
  });

  test('a margin note pinned to a passage is the one quoted', () {
    final notes = [
      CritiqueNote.fromJson({'chapter': 'c', 'focus': 'pov', 'note': 'whole', 'quote': null}),
      CritiqueNote.fromJson({'chapter': 'c', 'focus': 'pov', 'note': 'pinned', 'quote': 'She ran.'}),
    ];
    expect(noteFor(notes, 'pov')?.note, 'pinned');
    expect(noteFor(notes, 'rhythm'), isNull);
  });

  test('the report reads the critique fields', () {
    final report = AnalysisReport.fromJson({
      'analysis': 'chapter',
      'generated_at': '2026-12-07T00:00:00Z',
      'chapter_count': 1,
      'overview': 'Letter.',
      'is_opening': true,
      'sections': [
        {'focus': 'pov', 'reading': 'R', 'works': ['W'], 'checks': <Map<String, dynamic>>[], 'suggestions': ['S']},
      ],
      'margin_notes': [
        {'chapter': '07 The ferry.md', 'focus': 'pov', 'note': 'N', 'quote': 'Q'},
      ],
      'chapters': ['07 The ferry.md'],
      'measures': {'words': 4200, 'chapters': 1, 'chapter_words': null},
    });
    expect(report.isOpening, isTrue);
    expect(report.sections.single.works, ['W']);
    expect(report.marginNotes.single.quote, 'Q');
    expect(report.words, 4200);
  });
}
