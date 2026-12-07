import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/text_search.dart';

void main() {
  test('finds every match, case-insensitively, with the original casing', () {
    final r = findMatches('The moon rose. A moon, then THE MOON again.', 'the moon');
    expect(r.total, 2);
    expect(r.matches.map((m) => m.match), ['The moon', 'THE MOON']);
    expect(r.matches.first.offset, 0);
  });

  test('limits what it returns but counts everything', () {
    final r = findMatches('a a a a a', 'a', limit: 2);
    expect(r.total, 5);
    expect(r.matches, hasLength(2));
  });

  test('an empty query finds nothing', () {
    expect(findMatches('anything', '  ').total, 0);
  });

  test('snippets flatten whitespace and mark what was cut', () {
    final text = '${'word ' * 40}needle\n\nafter ${'more ' * 40}';
    final m = findMatches(text, 'needle').matches.single;
    expect(m.before.startsWith('…'), isTrue);
    expect(m.after.endsWith('…'), isTrue);
    expect(m.after.contains('\n'), isFalse);
  });

  group('locatePassage', () {
    test('the offset wins while the words are still there', () {
      expect(locatePassage('moon. moon. moon.', (quote: 'moon', offset: 6)), (from: 6, to: 10));
    });

    test('an edit above moves it to the nearest copy', () {
      expect(locatePassage('New line. moon. moon. moon.', (quote: 'moon', offset: 6)), (from: 10, to: 14));
    });

    test('a passage the author touched lands on its opening words', () {
      const text = 'Before. She opened the door slowly and saw nothing at all, changed.';
      final r = locatePassage(text, (quote: 'She opened the door slowly and saw nothing there.', offset: null));
      expect(r?.from, text.indexOf('She'));
    });

    test('words that are gone find nothing', () {
      expect(locatePassage('nothing here', (quote: 'elsewhere', offset: 3)), isNull);
    });
  });
}
