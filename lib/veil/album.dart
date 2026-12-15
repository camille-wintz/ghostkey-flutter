import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../media/library.dart';
import '../server/bible/api.dart';
import '../server/dto/bible.dart';
import '../server/media/api.dart';
import 'album_pages.dart';
import 'providers.dart';

// A card's photo album, the logic half: the moments a chapter offers, the
// draw of one into the album, and a picture's caption. The pages themselves
// are `album_pages.dart`. The desk's `album/hooks/`.

/// The server's cap on one card's gallery (lib/projects/entityImages.ts).
const albumMax = 24;

/// The server cuts a drawn picture's title here; a longer line wouldn't fit
/// under a print either.
const albumCaptionMax = 80;

/// The author's own words fit under a picture at this length.
const _ownCaptionMax = 60;

typedef MomentsKey = ({String projectId, String entityId, String chapterId});

/// The moments in one chapter worth a picture, for one card's album. One
/// model call, asked when a chapter is picked and kept for the sitting; a
/// failure is retried by invalidating it.
final chapterMomentsProvider = FutureProvider.family<List<ChapterMoment>, MomentsKey>(
  (ref, key) => chapterMoments(key.projectId, key.entityId, key.chapterId),
);

/// One picture asked for from a chapter.
class ChapterDraw {
  const ChapterDraw({required this.scene, required this.caption, required this.size, required this.chapterId});

  /// What the picture is of, in full.
  final String scene;
  final String caption;
  final DrawSize size;
  final String chapterId;

  factory ChapterDraw.ofMoment(ChapterMoment moment, String chapterId) => ChapterDraw(
    scene: moment.scene,
    caption: moment.caption,
    size: switch (moment.shape) {
      MomentShape.square => DrawSize.square,
      MomentShape.portrait => DrawSize.portrait,
      MomentShape.landscape => DrawSize.landscape,
    },
    chapterId: chapterId,
  );

  /// The author's own words. The image model knows nobody by name, so the
  /// card's looks go along.
  factory ChapterDraw.ofWords(String words, {required String name, required String looks, required String chapterId}) =>
      ChapterDraw(
        scene: looks.trim().isEmpty ? words : '$words\n\nWhat $name looks like: ${looks.trim()}',
        caption: shortCaption(words),
        size: DrawSize.landscape,
        chapterId: chapterId,
      );
}

/// The author's own words, short enough to write under a picture.
String shortCaption(String words) {
  if (words.length <= _ownCaptionMax) return words;
  final cut = words.substring(0, _ownCaptionMax);
  final space = cut.lastIndexOf(' ');
  return '${cut.substring(0, space < 1 ? 1 : space).trimRight()}…';
}

/// The item whose likeness a drawing for this card keeps: a character's
/// portrait. A place has no face to keep.
String? likenessOf(BibleEntity entity) =>
    entity.type == BibleEntityType.character && entity.imageAssetId != null ? entity.imageItemId : null;

class AlbumDrawState {
  const AlbumDrawState({this.pending, this.fresh, this.error});

  /// The picture being drawn, holding its place until it is on the card.
  final PendingPrint? pending;

  /// The library item just drawn, which comes up once.
  final String? fresh;
  final String? error;
}

typedef AlbumKey = ({String projectId, String entityId});

/// A little over the time a print takes to come up.
const albumDevelop = Duration(milliseconds: 2600);

/// Draws a chapter's moment into one card's album. It outlives the page
/// that asked — a draw takes a minute, and the author scrolls on or leaves —
/// so it is kept alive while it runs, and the picture goes on the card
/// through the container whether or not anyone is still looking.
class AlbumDrawNotifier extends Notifier<AlbumDrawState> {
  AlbumDrawNotifier(this.key);
  final AlbumKey key;

  @override
  AlbumDrawState build() => const AlbumDrawState();

  void _set(AlbumDrawState next) {
    if (ref.mounted) state = next;
  }

  void clearError() => _set(AlbumDrawState(pending: state.pending, fresh: state.fresh));

  /// Answers how the draw ended, for the caller to explain a padlock; null
  /// when one is already running.
  Future<DrawOutcome?> draw(ProviderContainer container, ChapterDraw draw, {String? likenessItemId}) async {
    if (state.pending != null) return null;
    final link = ref.keepAlive();
    final pending = PendingPrint(caption: draw.caption, shape: _shapeOf(draw.size));
    _set(AlbumDrawState(pending: pending));
    String? fresh;
    try {
      final outcome = await drawPicture(
        container,
        key.projectId,
        prompt: draw.scene,
        size: draw.size,
        title: draw.caption,
        chapterId: draw.chapterId,
        likenessItemId: likenessItemId,
      );
      switch (outcome) {
        case DrawDone(:final item):
          fresh = item.id;
          _set(AlbumDrawState(pending: pending, fresh: fresh));
          _set(AlbumDrawState(pending: pending, fresh: fresh, error: await _putOnCard(container, item.id)));
        case DrawFailed(:final message):
          _set(AlbumDrawState(error: message));
        case DrawLocked() || DrawSpent():
          _set(const AlbumDrawState());
      }
      return outcome;
    } finally {
      _set(AlbumDrawState(fresh: fresh, error: state.error));
      if (fresh == null) {
        link.close();
      } else {
        Timer(albumDevelop + const Duration(milliseconds: 400), () {
          _set(AlbumDrawState(error: state.error));
          link.close();
        });
      }
    }
  }

  /// The drawn picture on the card, and the card re-read with it; a refusal
  /// in words, or null.
  Future<String?> _putOnCard(ProviderContainer container, String itemId) async {
    String? error;
    try {
      final written = await patchBibleEntity(key.projectId, key.entityId, addImages: [itemId]);
      if (written.refusedImages.any((r) => r.reason == RefusedImageReason.galleryFull)) {
        error = 'A card holds $albumMax pictures at most.';
      }
    } catch (_) {
      error = "Couldn't change the gallery.";
    }
    container.invalidate(bibleProvider(key.projectId));
    final held = container.listen(bibleProvider(key.projectId).future, (_, _) {});
    try {
      await held.read();
    } catch (_) {
      // The page says the bible failed on its own.
    } finally {
      held.close();
    }
    return error;
  }
}

PrintShape _shapeOf(DrawSize size) => switch (size) {
  DrawSize.portrait => PrintShape.tall,
  DrawSize.square => PrintShape.square,
  DrawSize.landscape => PrintShape.wide,
};

final albumDrawProvider = NotifierProvider.autoDispose.family<AlbumDrawNotifier, AlbumDrawState, AlbumKey>(
  AlbumDrawNotifier.new,
);

/// The line under a picture is its title in the library, so it reads the
/// same wherever the picture is used. Through the container: the viewer
/// that asks is closing as it does.
Future<void> captionPicture(ProviderContainer container, String projectId, String itemId, String title) async {
  try {
    await patchMediaItem(projectId, itemId, title: title);
  } finally {
    container.invalidate(libraryProvider(projectId));
    container.invalidate(bibleProvider(projectId));
  }
}
