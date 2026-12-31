import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/locate_quote.dart';

void main() {
  // findUniqueQuoteRange is pinned by the shared case list
  // (typography_test.dart, lib/core/typography/cases.json).
  group('findQuoteRange, for scrolling', () {
    String? found(String doc, String quote) => switch (findQuoteRange(doc, quote)) {
      final r? => doc.substring(r.from, r.to),
      null => null,
    };

    test('the first copy of a repeated quote', () {
      expect(findQuoteRange('She smiled. She smiled.', 'She smiled.'), (from: 0, to: 11));
    });

    test('through typography', () {
      expect(found('Then: “Don’t go.” He went.', '"Don\'t go."'), '“Don’t go.”');
    });

    test('by its opening words when the tail drifted', () {
      expect(found('The lamp went out before dawn.', 'The lamp went out before she came.'), 'The lamp went out');
    });

    test('gone', () {
      expect(findQuoteRange('A dog.', 'cat'), null);
      expect(findQuoteRange('A dog.', '  '), null);
    });
  });

  group('resolveNote', () {
    test('no suggestion', () {
      expect((resolveNote('A cat.', 'cat', null) as NotApplicable).reason, Unappliable.noSuggestion);
    });

    test('a suggestion identical to the text', () {
      expect((resolveNote('A cat.', 'cat', 'cat') as NotApplicable).reason, Unappliable.noSuggestion);
    });

    test('a quote gone from the text', () {
      expect((resolveNote('A dog.', 'cat', 'kitten') as NotApplicable).reason, Unappliable.notFound);
    });

    test('an applicable note', () {
      final resolved = resolveNote('A cat sat.', 'cat', ' kitten ') as Applicable;
      expect(resolved.range, (from: 2, to: 5));
      expect(resolved.proposed, 'kitten');
    });
  });
}
