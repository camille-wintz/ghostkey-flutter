import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../media/library.dart';
import '../../../rooms/rooms.dart';
import '../../../server/dto/bible.dart';
import '../../../server/dto/projects.dart';
import '../../../ui/button.dart';
import '../../../ui/lock_notice.dart';
import '../../../veil/album.dart';
import '../../../veil/album_pages.dart';
import '../../../veil/providers.dart';
import '../../../veil/roster.dart';
import '../../project/project_root.dart';
import '../entity_pictures.dart';
import '../veil_section.dart';
import 'album_book.dart';
import 'album_invite.dart';
import 'album_pager.dart';
import 'album_picture_screen.dart';
import 'album_print.dart';
import 'album_slot.dart';
import 'draw_from_chapter_screen.dart';

/// The card's pictures as a photo album, while the card is being read: from
/// the library, or from a chapter, whose moment is drawn into the next empty
/// place. Ordering the pictures is edit mode's (`EntityGallery`). An empty
/// album is drawn only on a character's page, as an invitation. The desk's
/// `album/PhotoAlbum.tsx`, in its stacked look.
class PhotoAlbum extends ConsumerStatefulWidget {
  const PhotoAlbum({
    super.key,
    required this.projectId,
    required this.entity,
    required this.seriesId,
    required this.chapters,
    required this.looks,
    required this.adding,
    required this.onAdd,
  });
  final String projectId;
  final BibleEntity entity;
  final String? seriesId;

  /// The book's chapters in reading order.
  final List<DocumentSummary> chapters;

  /// What the card looks like, in words, for a draw from the author's own.
  final String looks;
  final bool adding;
  final VoidCallback onAdd;

  /// Whether the page shows an album for [entity] at all.
  static bool shows(BibleEntity entity) => entity.images.isNotEmpty || entity.type == BibleEntityType.character;

  @override
  ConsumerState<PhotoAlbum> createState() => _PhotoAlbumState();
}

class _PhotoAlbumState extends ConsumerState<PhotoAlbum> {
  int _spread = 0;
  int? _known;

  AlbumKey get _key => (projectId: widget.projectId, entityId: widget.entity.id);

  DocumentSummary? _chapterOf(String? id) => id == null ? null : widget.chapters.where((c) => c.id == id).firstOrNull;

  void _openChapter(DocumentSummary chapter) =>
      Navigator.of(context).pushNamed(routeForRoom(RoomKey.apparition), arguments: chapter.filename);

  Future<void> _draw() async {
    final entity = widget.entity;
    final draw = await Navigator.of(context).push<ChapterDraw>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => DrawFromChapterScreen(
          projectId: widget.projectId,
          entity: entity,
          seriesId: widget.seriesId,
          chapters: widget.chapters,
          looks: widget.looks,
        ),
      ),
    );
    if (draw == null || !mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final outcome = await ref
        .read(albumDrawProvider(_key).notifier)
        .draw(container, draw, likenessItemId: likenessOf(entity));
    if (outcome case DrawLocked(:final state) when mounted) explainLock(context, state, 'Drawing pictures');
  }

  void _view(EntityImage image) {
    final entity = widget.entity;
    final chapter = _chapterOf(image.chapterId);
    final container = ProviderScope.containerOf(context, listen: false);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AlbumPictureScreen(
          image: image,
          url: seriesAssetUrl(widget.seriesId, image.assetId),
          chapter: chapter?.label,
          isPortrait: entity.imageItemId == image.itemId,
          onOpenChapter: chapter == null ? null : () => _openChapter(chapter),
          onRename: (caption) => captionPicture(container, widget.projectId, image.itemId, caption),
          onMakePortrait: () =>
              setPortraitFrom(context, ref, projectId: widget.projectId, entityId: entity.id, image: image),
          onTakeOut: () => removeFromCard(context, ref, projectId: widget.projectId, entityId: entity.id, image: image),
        ),
      ),
    );
  }

  /// A picture that joins the album is shown: the album turns to its page.
  /// The one being drawn holds its place from the start, so nothing turns
  /// when it lands.
  int _spreadFor(List<AlbumPrint> prints, List<AlbumPage> pages) {
    final known = _known ?? prints.length;
    if (prints.length > known) _spread = spreadOf(pages, prints[known].key) ?? _spread;
    _known = prints.length;
    return math.min(_spread, pages.length ~/ 2 - 1);
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final drawing = ref.watch(albumDrawProvider(_key));
    final images = entity.images;
    final landed = images.any((i) => i.itemId == drawing.fresh);
    final prints = mountPrints(images, landed ? null : drawing.pending);
    final empty = prints.isEmpty;
    if (empty && entity.type != BibleEntityType.character) return const SizedBox.shrink();

    final full = images.length >= albumMax;
    final pages = layPages(prints, withSlot: !full);
    final spreads = pages.length ~/ 2;
    final spread = _spreadFor(prints, pages);
    final name = titleCase(entity.name);
    final busy = drawing.pending != null;
    final error = drawing.error;

    List<Widget> page(AlbumPage page, AlbumSide side, double width) {
      if (empty) {
        return [
          if (side == AlbumSide.left)
            AlbumSlot(
              label: 'The first picture goes here.',
              maxWidth: width,
              busy: widget.adding,
              onPressed: widget.onAdd,
            )
          else
            AlbumInvite(name: name, onDraw: _draw, onLibrary: widget.onAdd, adding: widget.adding),
        ];
      }
      return [
        for (final print in page.prints)
          AlbumPrintFigure(
            key: ValueKey(print.key),
            print: print,
            url: print.image == null ? null : seriesAssetUrl(widget.seriesId, print.image!.thumbAssetId),
            fresh: print.image != null && print.image!.itemId == drawing.fresh,
            chapter: _chapterOf(print.image?.chapterId)?.label,
            maxWidth: width,
            onOpen: () => _view(print.image!),
            onOpenChapter: switch (_chapterOf(print.image?.chapterId)) {
              final chapter? => () => _openChapter(chapter),
              null => null,
            },
          ),
        if (page.slot)
          AlbumSlot(label: 'Room for the next one.', maxWidth: width, busy: widget.adding, onPressed: widget.onAdd),
      ];
    }

    return VeilSection(
      label: 'Photo album',
      trailing: images.isEmpty
          ? null
          : Text(
              images.length == 1 ? '1 picture' : '${images.length} pictures',
              style: DsStyle.prose(const DsStep(16, 20), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!empty && !full) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                GkButton(
                  label: 'Add from library',
                  variant: ButtonVariant.outline,
                  busy: widget.adding,
                  leading: Icon(LucideIcons.imagePlus, size: 16, color: Ds.soft),
                  onPressed: widget.onAdd,
                ),
                GkButton(
                  label: 'Draw from a chapter',
                  variant: ButtonVariant.outline,
                  disabled: busy,
                  leading: Icon(LucideIcons.penLine, size: 16, color: Ds.soft),
                  onPressed: _draw,
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          AlbumBook(pages: pages, spread: spread, page: page, keepBlank: empty),
          if (spreads > 1) ...[
            const SizedBox(height: 12),
            AlbumPager(
              spread: spread,
              spreads: spreads,
              pages: pages.length,
              onTurn: (next) => setState(() => _spread = next),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(error, style: DsStyle.ui(DsText.ui, color: Ds.destructive)),
            ),
          ],
        ],
      ),
    );
  }
}
