import '../server/dto/bible.dart';

/// A character's card is turned over once they have a portrait. The one place
/// that says so: the wall, the "next to unlock" pick and the face-down page
/// all ask here. The desk's `cast-cards/unlocked.ts`.
bool isUnlocked(BibleEntity entity) => entity.imageAssetId != null && entity.imageAssetId!.isNotEmpty;

/// A character with no face and nothing written: their page is the face-down
/// card and the ways to turn it over, not a dossier of empty sections.
bool isBlank(BibleEntity entity) =>
    entity.type == BibleEntityType.character && !isUnlocked(entity) && entity.notes.trim().isEmpty;

/// Each deck's backs in the desk's order (`DECKS` in cast-cards/cardBack.ts),
/// as paths under assets/cast-backs/.
const _decks = {
  CardSet.mystic: ['crystal', 'moth', 'hands', 'moon', 'skull', 'palms', 'butterfly', 'serpent'],
  CardSet.dark: ['dark/sweep', 'dark/drift', 'dark/sweep-mirror', 'dark/drift-mirror', 'dark/sweep-turned', 'dark/drift-turned'],
  CardSet.cozy: ['cozy/scallop', 'cozy/arch', 'cozy/scribble', 'cozy/ripple', 'cozy/bloom', 'cozy/meadow', 'cozy/starlit', 'cozy/leaves'],
};

/// The back a face-down card shows, picked from the entity's key so a card
/// keeps its back on every device — the same hash as the desk's
/// `cardBackFor`, so a card has the same back on the phone and the desk.
String cardBackFor(String entityKey, [CardSet deck = CardSet.mystic]) {
  final backs = _decks[deck]!;
  var hash = 0;
  for (final rune in entityKey.runes) {
    // JS iterates code points and takes the first UTF-16 unit of each.
    final unit = String.fromCharCode(rune).codeUnitAt(0);
    hash = (hash * 31 + unit) & 0xFFFFFFFF;
  }
  return 'assets/cast-backs/${backs[hash % backs.length]}.webp';
}

/// Whether a deck's backs carry their own frame for the name — the cozy ones'
/// cream panel in the middle. The desk's `framesName`.
bool framesName(CardSet deck) => deck == CardSet.cozy;

/// The characters on the wall, the face-down ones and the count of turned.
typedef CastCount = ({int turned, int total});

CastCount castCount(List<BibleEntity> entities) {
  final cast = entities.where((e) => e.type == BibleEntityType.character && !e.hidden);
  return (turned: cast.where(isUnlocked).length, total: cast.length);
}

/// Which card the wall offers to turn over: of the characters still
/// face-down, the one this book mentions most. The desk's `useNextToUnlock`.
typedef NextToUnlock = ({BibleEntity entity, int waiting});

NextToUnlock? nextToUnlock(List<BibleEntity> entities) {
  final locked = entities.where((e) => e.type == BibleEntityType.character && !e.hidden && !isUnlocked(e)).toList()
    ..sort((a, b) {
      final byMentions = b.mentionCount.compareTo(a.mentionCount);
      return byMentions != 0 ? byMentions : a.name.compareTo(b.name);
    });
  if (locked.isEmpty) return null;
  return (entity: locked.first, waiting: locked.length - 1);
}

/// A book long enough for a dossier to have something to read: under this
/// the interview leads. The desk's `AUTO_DOSSIER_MIN_WORDS`.
const int autoDossierMinWords = 10000;

/// Which way into a blank card leads. A long enough book leads with reading
/// it; a shorter one leads with the interview, since the author knows more
/// than the pages do. Reading stays on offer whenever it can run, and an
/// unknown length ([words] null) never demotes it. The desk's `useCardDoors`.
enum CardDoor { fill, interview }

CardDoor leadDoor({required bool canFill, required int? words}) =>
    canFill && (words == null || words >= autoDossierMinWords) ? CardDoor.fill : CardDoor.interview;

/// Answers the interview has filed into a dossier: each is a paragraph
/// opening on its bold label. The desk's `answersIn`.
int answersIn(String notes) => RegExp(r'^\*\*.+?\*\*', multiLine: true).allMatches(notes).length;

/// How many of a character's ten GMC cells hold anything — the author's own
/// first, the dossier's reading where the author left one blank.
int gmcFilled(BibleEntity entity, List<DossierGlanceItem> glance) {
  final suggested = {for (final c in glance) c.label: c.value};
  var filled = 0;
  for (final q in const ['Goal', 'Motivation', 'Conflict', 'Wound', 'Arc']) {
    for (final s in const ['External', 'Internal']) {
      final label = gmcLabel(s, q);
      if ((entity.gmc[label] ?? '').trim().isNotEmpty || (suggested[label] ?? '').trim().isNotEmpty) filled++;
    }
  }
  return filled;
}

const int gmcCells = 10;
