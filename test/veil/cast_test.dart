import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/veil/cast.dart';

BibleEntity _character(
  String name, {
  int mentions = 0,
  String notes = '',
  String? portrait,
  bool hidden = false,
  BibleEntityType type = BibleEntityType.character,
}) => BibleEntity.fromJson({
  'id': 'id-$name',
  'key': name.toLowerCase(),
  'type': type.name,
  'name': name,
  'mention_count': mentions,
  'hidden': hidden,
  'notes': notes,
  'image_asset_id': ?portrait,
});

void main() {
  group('cardBackFor', () {
    // The desk's own picks for these keys (`cardBackFor` in cast-cards), so a
    // card has the same back on the phone and the desk.
    test('deals the same back as the desk', () {
      expect(cardBackFor('elias-thorne'), 'assets/cast-backs/serpent.webp');
      expect(cardBackFor('mara'), 'assets/cast-backs/moon.webp');
      expect(cardBackFor('céleste'), 'assets/cast-backs/palms.webp');
      expect(cardBackFor('大卫'), 'assets/cast-backs/skull.webp');
      expect(cardBackFor('x'), 'assets/cast-backs/crystal.webp');
    });

    test('deals from the series\' deck, the desk\'s picks again', () {
      expect(cardBackFor('elias-thorne', CardSet.dark), 'assets/cast-backs/dark/drift-turned.webp');
      expect(cardBackFor('mara', CardSet.dark), 'assets/cast-backs/dark/drift-mirror.webp');
      expect(cardBackFor('大卫', CardSet.dark), 'assets/cast-backs/dark/sweep.webp');
      expect(cardBackFor('elias-thorne', CardSet.cozy), 'assets/cast-backs/cozy/leaves.webp');
      expect(cardBackFor('mara', CardSet.cozy), 'assets/cast-backs/cozy/ripple.webp');
      expect(cardBackFor('大卫', CardSet.cozy), 'assets/cast-backs/cozy/bloom.webp');
    });

    test('a bible the server has not dealt yet reads as mystic', () {
      expect(CardSet.parse(null), CardSet.mystic);
      expect(CardSet.parse('cozy'), CardSet.cozy);
      expect(CardSet.parse('tarot'), CardSet.mystic);
    });
  });

  group('the cast', () {
    test('a portrait turns a card over; a blank card has neither face nor words', () {
      expect(isUnlocked(_character('Ada', portrait: 'a1')), isTrue);
      expect(isBlank(_character('Ada')), isTrue);
      expect(isBlank(_character('Ada', notes: 'Born in Lyon.')), isFalse);
      expect(isBlank(_character('Lyon', type: BibleEntityType.place)), isTrue);
      expect(isBlank(_character('Lyon', type: BibleEntityType.place, notes: 'A river town.')), isFalse);
    });

    test('counts turned cards among the visible characters', () {
      final count = castCount([
        _character('Ada', portrait: 'a1'),
        _character('Bo'),
        _character('Cy', hidden: true),
        _character('Lyon', type: BibleEntityType.place),
      ]);
      expect(count, (turned: 1, total: 2));
    });

    test('next to unlock is the face-down character the book names most', () {
      final next = nextToUnlock([
        _character('Ada', mentions: 40, portrait: 'a1'),
        _character('Bo', mentions: 3),
        _character('Cy', mentions: 12),
        _character('Di', mentions: 12),
        _character('Ed', mentions: 99, hidden: true),
      ]);
      expect(next?.entity.name, 'Cy');
      expect(next?.waiting, 2);
      expect(nextToUnlock([_character('Ada', portrait: 'a1')]), isNull);
    });
  });

  group('leadDoor', () {
    test('a long enough book leads with reading it', () {
      expect(leadDoor(canFill: true, words: 50000), CardDoor.fill);
      expect(leadDoor(canFill: true, words: null), CardDoor.fill);
    });

    test('a short book, or none to read, leads with the interview', () {
      expect(leadDoor(canFill: true, words: 2000), CardDoor.interview);
      expect(leadDoor(canFill: false, words: 50000), CardDoor.interview);
    });
  });

  test('answersIn counts the filed answers', () {
    expect(answersIn('**Childhood.** Lyon.\n\nPlain line\n**Fear.** Water.'), 2);
    expect(answersIn(''), 0);
  });
}
