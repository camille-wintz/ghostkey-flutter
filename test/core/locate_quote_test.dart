import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/core/locate_quote.dart';

void main() {
  // findUniqueQuoteRange is pinned by the shared case list
  // (typography_test.dart, lib/core/typography/cases.json).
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
