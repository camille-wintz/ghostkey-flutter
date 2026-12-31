import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/words.dart';
import '../corkboard/providers.dart' show boardProvider, boardsProvider;
import '../ectoplasm/maps.dart';
import '../mara/plots.dart' show plotProvider, plotsProvider;
import '../screens/apparition/providers.dart' as apparition;
import '../server/bible/duplicates.dart';
import '../server/dto/bible.dart';
import '../server/errors.dart';
import '../timelines/providers.dart';
import 'language/glossary.dart';
import 'providers.dart';

// Two cards that may be one thing, and the author's answer. The phone web asks
// the same question in src/mobile/rooms/veil/duplicates.

typedef CardPair = ({BibleEntity a, BibleEntity b});

/// The pairs still to ask about. Read again whenever a card is added, renamed,
/// hidden or gone, since any of those can make a pair or end one.
class DuplicatePairs extends AsyncNotifier<List<DuplicatePair>> {
  DuplicatePairs(this.projectId);
  final String projectId;

  @override
  Future<List<DuplicatePair>> build() async {
    final names = await ref.watch(bibleProvider(projectId).selectAsync(_shownNames));
    return names.contains('\n') ? listDuplicateCards(projectId) : const [];
  }

  /// What an answer left open, so an answered pair is not asked about again
  /// while the cards are re-read, or if that read fails.
  void leave(List<DuplicatePair> open) => state = AsyncData(open);
}

/// Every shown card, one to a line.
String _shownNames(BibleResponse bible) => [
  for (final e in bible.entities)
    if (!e.hidden) '${e.id}:${e.name}',
].join('\n');

final duplicatePairsProvider = AsyncNotifierProvider.autoDispose.family<DuplicatePairs, List<DuplicatePair>, String>(
  DuplicatePairs.new,
);

/// The pairs whose cards are both on the roster.
final duplicateCardsProvider = Provider.autoDispose.family<List<CardPair>, String>((ref, projectId) {
  final entities = ref.watch(bibleProvider(projectId)).value?.entities ?? const [];
  final shown = {
    for (final e in entities)
      if (!e.hidden) e.id: e,
  };
  return [
    for (final pair in ref.watch(duplicatePairsProvider(projectId)).value ?? const <DuplicatePair>[])
      if ((shown[pair.a], shown[pair.b]) case (final a?, final b?)) (a: a, b: b),
  ];
});

// The answers take the container rather than a widget's ref, so one that
// outlives its page still re-reads what it changed.

/// They are one thing: [keep] stays whole, [drop] is deleted. Everything that
/// shows a card is read again before this returns.
Future<void> keepOneCard(
  ProviderContainer container,
  String projectId, {
  required BibleEntity keep,
  required BibleEntity drop,
}) async {
  await _answer(container, projectId, () => mergeDuplicateCards(projectId, keepId: keep.id, dropId: drop.id));
  _rereadCards(container, projectId);
  try {
    await container.read(bibleProvider(projectId).future);
  } catch (e) {
    // The merge has landed; the page draws its own failed read.
    debugPrint('[veil:duplicates] re-read failed: $e');
  }
}

/// They are two things: the pair is not asked about again.
Future<void> keepBothCards(ProviderContainer container, String projectId, CardPair pair) =>
    _answer(container, projectId, () => markCardsDistinct(projectId, (a: pair.a.id, b: pair.b.id)));

Future<void> _answer(
  ProviderContainer container,
  String projectId,
  Future<List<DuplicatePair>> Function() write,
) async {
  try {
    final open = await write();
    container.read(duplicatePairsProvider(projectId).notifier).leave(open);
  } catch (e) {
    // A card gone since, or an answer lost on its way back: what is on screen
    // may no longer be so.
    container.invalidate(bibleProvider(projectId));
    container.invalidate(duplicatePairsProvider(projectId));
    rethrow;
  }
}

/// Every read a card's id or name is in. A merge can touch any book of the
/// series: its arcs, its boards, the maps its places stand on.
void _rereadCards(ProviderContainer container, String projectId) {
  container.invalidate(bibleProvider(projectId));
  container.invalidate(dossiersProvider(projectId));
  container.invalidate(apparition.bibleProvider(projectId));
  container.invalidate(apparition.dossiersProvider(projectId));
  container.invalidate(glossaryProvider);
  container.invalidate(mapsProvider(projectId));
  container.invalidate(mapProvider);
  container.invalidate(placeIndexProvider(projectId));
  container.invalidate(timelinesProvider);
  container.invalidate(plotsProvider);
  container.invalidate(plotProvider);
  container.invalidate(boardsProvider(projectId));
  container.invalidate(boardProvider);
}

/// What to tell the author when an answer did not land.
String duplicateError(Object e) => switch (e) {
  ServerError(code: 'not_found') => 'One of these cards is already gone, so nothing was changed.',
  _ => messageFor(e),
};

/// Chapters a card is in, across every book: two cards for one thing often
/// come from two books, and "no chapter" would be wrong of the other book's.
int chaptersAcrossBooks(BibleEntity entity) =>
    entity.books.isEmpty ? entity.mentionCount : entity.books.fold(0, (sum, book) => sum + book.mentionCount);

int picturesOn(BibleEntity entity) => {?entity.imageItemId, for (final image in entity.images) image.itemId}.length;

/// What is deleted with a card when the other one is kept, a line each. Empty
/// when nothing is written on it. [languageWords] is null for any kind but a
/// language, and [unknownWords] when its words could not be read.
List<String> writingLost(BibleEntity entity, {required int ties, int? languageWords}) {
  final dossier = countWords(entity.notes);
  final gmc = entity.gmc.values.where((v) => v.trim().isNotEmpty).length;
  return [
    if (dossier > 0) 'Its dossier, ${plural(dossier, 'word')}',
    if (entity.description.trim().isNotEmpty) 'Its description',
    if (gmc > 0) plural(gmc, 'GMC answer'),
    if (ties > 0) plural(ties, 'tie'),
    if (languageWords == unknownWords)
      'Every word in its dictionary'
    else if (languageWords != null && languageWords > 0)
      '${plural(languageWords, 'word')} in its dictionary',
  ];
}

const unknownWords = -1;

/// What of [entity] joins the card kept.
String whatJoins(BibleEntity entity) {
  final chapters = chaptersAcrossBooks(entity);
  final pictures = picturesOn(entity);
  return [
    'names',
    if (chapters > 0) plural(chapters, 'chapter'),
    if (pictures > 0) plural(pictures, 'picture'),
  ].join(', ');
}

const _openingChars = 420;

/// The start of a long dossier, cut between paragraphs where one ends in time
/// and between words where none does. Null when [notes] is short enough whole.
String? dossierOpening(String notes) {
  final text = notes.trim();
  if (text.length <= _openingChars * 1.5) return null;
  final paragraph = text.lastIndexOf('\n\n', _openingChars);
  if (paragraph > _openingChars ~/ 2) return text.substring(0, paragraph);
  final space = text.lastIndexOf(RegExp(r'\s'), _openingChars);
  return '${text.substring(0, space > 0 ? space : _openingChars).trimRight()}…';
}
