import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mara/plots.dart';
import '../mara/providers.dart';
import '../server/dto/bible.dart';
import '../server/dto/plan.dart';
import '../server/dto/plots.dart';
import '../server/plots/api.dart';

// A character's arcs, as the desk's `useEntityArcs` / `useArcGroups` /
// `useArcSteps`: the plots of Mara that follow the card, read off every book
// of its series, since the card is the series' and an arc is made in one book.

/// The length from which an arc is offered from a book. Under it there is too
/// little story for a character to change across (the desk's `ARC_MIN_WORDS`).
const int arcMinWords = 5000;

/// A book of the series, as an arc is asked of it.
typedef ArcBook = ({String projectId, String title, int chapters});

/// A book and the arcs read from it.
typedef ArcGroup = ({ArcBook book, List<Plot> arcs});

/// The books a card's arcs may be in. A card with no book of its own yet is
/// looked for in the one being viewed.
List<ArcBook> arcBooks(BibleEntity entity, String projectId) => entity.books.isEmpty
    ? [(projectId: projectId, title: '', chapters: entity.chapters.length)]
    : [
        for (final book in entity.books)
          (projectId: book.projectId, title: book.title, chapters: book.chapters.length),
      ];

/// A card's arcs as its page lays them out.
class EntityArcs {
  const EntityArcs({required this.groups, required this.open, required this.ready, required this.rereading, required this.failed});

  /// One per book that has an arc, in the series' order.
  final List<ArcGroup> groups;

  /// The books an arc can still be read from, the one being viewed first.
  final List<ArcBook> open;

  /// Every book has answered, one way or the other.
  final bool ready;

  /// A list is being read again: a run just landed, and [open] may still name
  /// the book it traced.
  final bool rereading;

  /// The books whose arcs could not be read. None is offered from them: one
  /// may be there already, and making it again is paid for.
  final List<String> failed;

  static EntityArcs of({
    required BibleEntity entity,
    required String projectId,
    required Map<String, AsyncValue<List<Plot>>> plots,
    required Map<String, AsyncValue<int>> words,
  }) {
    final books = arcBooks(entity, projectId);
    final groups = [
      for (final book in books)
        if ([...?plots[book.projectId]?.value?.where((p) => p.entityId == entity.id)] case final arcs
            when arcs.isNotEmpty)
          (book: book, arcs: arcs),
    ];
    final traced = {for (final group in groups) group.book.projectId};
    final appearsIn = books.where((b) => b.chapters > 0).toList();
    final asked = appearsIn.isNotEmpty ? appearsIn : books.where((b) => b.projectId == projectId).toList();
    final open = [
      for (final book in asked)
        if (!traced.contains(book.projectId) &&
            (plots[book.projectId]?.hasValue ?? false) &&
            (words[book.projectId]?.value ?? 0) >= arcMinWords)
          book,
    ];
    bool settled(AsyncValue<Object?>? read) => read != null && (read.hasValue || read.hasError);
    return EntityArcs(
      groups: groups,
      open: [
        ...open.where((b) => b.projectId == projectId),
        ...open.where((b) => b.projectId != projectId),
      ],
      ready: books.every((b) => settled(plots[b.projectId]) && settled(words[b.projectId])),
      rereading: books.any((b) => plots[b.projectId]?.isLoading ?? false),
      failed: [
        for (final book in books)
          if (plots[book.projectId] case final read? when read.hasError && !read.hasValue) book.projectId,
      ],
    );
  }
}

/// One card of an arc: a board's beat, or a paragraph of an outline. A label
/// is a section title and has no text.
typedef ArcBeat = ({String id, String title, String text, bool label});

typedef ArcKey = ({String projectId, String plotId, PlotMode mode, String? storyMapId});

ArcKey arcKey(String projectId, Plot plot) =>
    (projectId: projectId, plotId: plot.id, mode: plot.mode, storyMapId: plot.storyMapId);

/// An outline's titled paragraphs.
final plotParagraphsProvider = FutureProvider.autoDispose
    .family<List<OutlineParagraph>, ({String projectId, String plotId})>(
      (ref, key) => listPlotParagraphs(key.projectId, key.plotId),
    );

/// An arc's cards either way it is kept.
final arcBeatsProvider = Provider.autoDispose.family<AsyncValue<List<ArcBeat>>, ArcKey>((ref, key) {
  if (key.mode == PlotMode.cards) {
    return ref.watch(storyMapsProvider(key.projectId)).whenData((maps) {
      final board = maps.where((m) => m.id == key.storyMapId).firstOrNull;
      return [
        for (final StoryCard card in board?.cards ?? const [])
          (id: card.id, title: card.title, text: card.description, label: card.isLabel),
      ];
    });
  }
  return ref
      .watch(plotParagraphsProvider((projectId: key.projectId, plotId: key.plotId)))
      .whenData(
        (paragraphs) => [
          for (final (i, p) in paragraphs.indexed) (id: 'p$i', title: p.title ?? '', text: p.text, label: p.heading),
        ],
      );
});

/// Read an arc again: what changed in Mara, or a read that failed.
void refreshArc(WidgetRef ref, ArcKey key) => key.mode == PlotMode.cards
    ? ref.invalidate(storyMapsProvider(key.projectId))
    : ref.invalidate(plotParagraphsProvider((projectId: key.projectId, plotId: key.plotId)));

/// A beat with its place in the arc, counted from 1 past the labels.
typedef ArcStep = ({int n, ArcBeat beat});

/// A run of beats under one section title, or under none.
typedef ArcPart = ({String name, List<ArcStep> steps});

/// An arc's beats under their section titles. A title with nothing under it is
/// left out.
List<ArcPart> arcParts(List<ArcBeat> beats) {
  final parts = <ArcPart>[];
  var n = 0;
  for (final beat in beats) {
    if (beat.label) {
      parts.add((name: beat.title, steps: []));
      continue;
    }
    if (parts.isEmpty) parts.add((name: '', steps: []));
    parts.last.steps.add((n: ++n, beat: beat));
  }
  return parts.where((p) => p.steps.isNotEmpty).toList();
}

/// Read the books' plots again, where the first read failed.
void refreshArcLists(WidgetRef ref, Iterable<String> projectIds) {
  for (final id in projectIds) {
    ref.invalidate(plotsProvider(id));
  }
}
