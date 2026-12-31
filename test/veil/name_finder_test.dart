import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/bible.dart';
import 'package:ghostkey/veil/name_finder.dart';

BibleEntity _card(String type, String name, {List<String> aliases = const [], bool hidden = false}) =>
    BibleEntity.fromJson({
      'id': name,
      'key': name.toLowerCase(),
      'type': type,
      'name': name,
      'aliases': aliases,
      'hidden': hidden,
    });

void main() {
  final finder = NameFinder([
    _card('term', 'glasscoin'),
    _card('place', 'the Haunt'),
    _card('character', 'Odile Marsh', aliases: ['Odile', 'the professor']),
    _card('character', "D'Arcy"),
    _card('character', 'Ghost', hidden: true),
  ]);

  /// The card under the caret at `|`, or under the selection between two.
  String? at(String marked) {
    final from = marked.indexOf('|');
    final to = marked.lastIndexOf('|');
    final text = marked.replaceAll('|', '');
    return finder.at(text, from, to == from ? from : to - 1)?.name;
  }

  test('a caret in a name, or at either end of it, finds the card', () {
    expect(at('Then Odile Ma|rsh read.'), 'Odile Marsh');
    expect(at('Then |Odile Marsh read.'), 'Odile Marsh');
    expect(at('Then Odile Marsh| read.'), 'Odile Marsh');
    expect(at('Then Odile Marsh r|ead.'), isNull);
    expect(at('Then Odi|le read.'), 'Odile Marsh');
  });

  test('a selection finds the name it is on, a possessive included, not a passage around it', () {
    expect(at("Then |Odile|'s letter."), 'Odile Marsh');
    expect(at("Then |Odile's| letter."), 'Odile Marsh');
    expect(at('Then Odile |Marsh| read.'), 'Odile Marsh');
    expect(at('|Then Odile Marsh read.|'), isNull);
    expect(at('Then |Odile Marsh read the letter.|'), isNull);
  });

  test('places and terms open however they are written; a description does not', () {
    expect(at('She saw the Ha|unt.'), 'the Haunt');
    expect(at('Glass|coin buys one answer.'), 'glasscoin');
    expect(at('One glass|coin left.'), 'glasscoin');
    expect(at('One glass|coins left.'), isNull);
    expect(at('Ask the prof|essor.'), isNull);
    expect(at('A Gh|ost.'), isNull);
  });

  test('apostrophes match straight or curled, and a long paragraph is searched near the caret', () {
    expect(at('Then D’Ar|cy left.'), "D'Arcy");
    expect(at('${'word ' * 5000}Odi|le${' word' * 5000}'), 'Odile Marsh');
  });

  test('nothing to look for finds nothing', () => expect(NameFinder(const []).at('Odile', 1, 1), isNull));
}
