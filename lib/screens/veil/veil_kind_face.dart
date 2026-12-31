import '../../server/dto/bible.dart';

/// One kind of card as Veil shows it before any card is read: its name, a line
/// on what is behind it, its picture, and what its page says while empty.
///
/// The pictures are the design's own files (`assets/veil/`, the same ones the
/// phone web draws), dark in every theme as a card's art is.
class VeilKindFace {
  const VeilKindFace({
    required this.name,
    required this.line,
    required String art,
    required this.emptyTitle,
    required this.emptyLine,
    required this.add,
    this.find = 'Find them in my manuscript',
  }) : art = 'assets/veil/$art.svg';

  final String name;
  final String line;
  final String art;
  final String emptyTitle;
  final String emptyLine;
  final String add;
  final String find;

  static VeilKindFace of(BibleEntityType type) => switch (type) {
    BibleEntityType.character => const VeilKindFace(
      name: 'Characters',
      line: 'Who they are, and why',
      art: 'characters',
      emptyTitle: 'No one here yet',
      emptyLine: 'Add your first character, or let Veil find them in your manuscript.',
      add: 'Add a character',
    ),
    BibleEntityType.place => const VeilKindFace(
      name: 'Places',
      line: 'Where it all happens',
      art: 'places',
      emptyTitle: 'Nowhere to go yet',
      emptyLine: 'Towns, bedrooms, kingdoms: anywhere your story happens.',
      add: 'Add a place',
    ),
    BibleEntityType.magic => const VeilKindFace(
      name: 'Magic',
      line: 'Rules, costs, limits',
      art: 'magic',
      emptyTitle: 'No magic yet',
      emptyLine: 'Write down what it can do, what it can’t, and what it costs.',
      add: 'Add some magic',
      find: 'Find it in my manuscript',
    ),
    BibleEntityType.creature => const VeilKindFace(
      name: 'Creatures & peoples',
      line: 'What walks the night',
      art: 'creatures-and-peoples',
      emptyTitle: 'Nothing stirring yet',
      emptyLine: 'Wolves, fae, or ordinary townsfolk: who shares your world?',
      add: 'Add a creature or people',
    ),
    BibleEntityType.organization => const VeilKindFace(
      name: 'Organizations',
      line: 'Packs, courts, orders',
      art: 'organizations',
      emptyTitle: 'No allegiances yet',
      emptyLine: 'The groups your characters belong to, serve, or run from.',
      add: 'Add an organization',
    ),
    BibleEntityType.language => const VeilKindFace(
      name: 'Languages',
      line: 'Tongues and scripts',
      art: 'languages',
      emptyTitle: 'Not a word yet',
      emptyLine: 'Keep your tongues, scripts and naming rules in one place.',
      add: 'Add a language',
    ),
    BibleEntityType.term => const VeilKindFace(
      name: 'Terms',
      line: 'The words only your world uses',
      art: 'terms',
      emptyTitle: 'No terms yet',
      emptyLine: 'Collect your invented words, so each one stays spelled one way.',
      add: 'Add a term',
    ),
  };
}
