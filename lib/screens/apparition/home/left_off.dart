import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../access/capability.dart';
import '../../../core/dates.dart';
import '../../../core/words.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/projects.dart';
import '../../../server/providers.dart';
import '../../../ui/button.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';
import '../../project/project_root.dart';
import '../providers.dart';
import 'apparition_home.dart';
import 'soft_line.dart';

/// Where the writer left off: the last chapter touched, as the home's big
/// door: when, its name, what changed in it last, its place and size, with its
/// number ghosted huge behind it.
///
/// A book with no chapters never shows the card: the chapter list gives way
/// to "Start writing" (start_writing.dart).
class LeftOff extends ConsumerWidget {
  const LeftOff({super.key, required this.onOpen});
  final OpenChapter onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(ProjectScope.of(context))).value;
    if (project == null) return const SizedBox.shrink();
    DocumentSummary? latest;
    var position = 0;
    for (final (i, chapter) in chaptersInTree(project.chapters).indexed) {
      if (latest == null || chapter.updatedAt.compareTo(latest.updatedAt) > 0) {
        latest = chapter;
        position = i + 1;
      }
    }
    if (latest == null) return const SizedBox.shrink();
    final chapter = latest;
    final folder = project.chapters
        .whereType<ChapterGroup>()
        .where((group) => group.chapters.any((c) => c.id == chapter.id))
        .firstOrNull;

    // Asked per version, and only while the home is showing: under an open
    // chapter this widget is paused, so the autosaves there ask for nothing.
    final note = ref.watch(capabilityProvider('poltergeist.change_note')).granted
        ? ref.watch(
            changeNoteProvider((projectId: ProjectScope.of(context), documentId: chapter.id, version: chapter.version)),
          )
        : const AsyncData<String?>(null);

    return _Card(
      chapter: chapter,
      position: position,
      folder: folder?.name,
      note: note.value,
      noteLoading: note.isLoading,
      onOpen: () => onOpen(chapter.filename),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.chapter,
    required this.position,
    required this.folder,
    required this.note,
    required this.noteLoading,
    required this.onOpen,
  });
  final DocumentSummary chapter;
  final int position;
  final String? folder;

  /// What changed in the chapter last, in a sentence or two.
  final String? note;
  final bool noteLoading;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final when = relativeTime(chapter.updatedAt);
    final meta = DsStyle.ui(DsText.ui, color: Ds.low).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    return LitSurface(
      onPressed: onOpen,
      semanticLabel: 'Keep writing ${chapter.label}',
      padding: EdgeInsets.zero,
      clip: true,
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -36,
            child: ExcludeSemantics(
              child: Text(
                '$position',
                textScaler: TextScaler.noScaling,
                style: DsStyle.prose(const DsStep(190, 190), color: Ds.accentMix(8), weight: FontWeight.w300),
              ),
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 220),
            padding: const EdgeInsets.all(24),
            // The gap between is the card's own height, not a spacer: the
            // column has no fixed height to spread over.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(when.isEmpty ? 'Where you left off' : 'Where you left off · $when', color: Ds.accent400),
                const SizedBox(height: 14),
                BrandTitle(chapter.label, maxLines: 3),
                if (note != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    note!,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: SoftLine.style.copyWith(color: Ds.soft),
                  ),
                ] else if (noteLoading) ...[
                  const SizedBox(height: 14),
                  Text('Reading the latest changes…', style: meta),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    Text('Ch. $position', style: meta),
                    if (folder != null) Text(folder!, maxLines: 1, overflow: TextOverflow.ellipsis, style: meta),
                    if (chapter.wordCount != null)
                      Text(chapter.wordCount == 1 ? '1 word' : '${formatWords(chapter.wordCount!)} words', style: meta),
                  ],
                ),
                const SizedBox(height: 28),
                // The whole card is the button; this only wears its clothes.
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: IntrinsicWidth(
                      child: GkButton(label: 'Keep writing', lit: true, onPressed: () {}),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
