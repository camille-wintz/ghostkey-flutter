import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/bible.dart';
import '../../../server/dto/projects.dart';
import '../../../ui/button.dart';
import '../../../ui/field.dart';
import '../../../ui/press.dart';
import '../../../ui/text.dart';
import '../../../veil/album.dart';
import '../../../veil/providers.dart';
import '../../../veil/roster.dart';
import 'moment_row.dart';

/// Pick a chapter, then a moment in it, and have that drawn for the card's
/// album. The chapters the card is in come first; the moments are read off
/// the chapter once it is picked, and the author's own words do as well.
/// Pops with the [ChapterDraw]; the album draws it, so the author is back
/// reading while it develops. The desk's `DrawFromChapterModal`, as a page.
class DrawFromChapterScreen extends ConsumerStatefulWidget {
  const DrawFromChapterScreen({
    super.key,
    required this.projectId,
    required this.entity,
    required this.seriesId,
    required this.chapters,
    required this.looks,
  });
  final String projectId;
  final BibleEntity entity;
  final String? seriesId;
  final List<DocumentSummary> chapters;
  final String looks;

  @override
  ConsumerState<DrawFromChapterScreen> createState() => _DrawFromChapterScreenState();
}

class _DrawFromChapterScreenState extends ConsumerState<DrawFromChapterScreen> {
  late final List<DocumentSummary> _here = [
    for (final c in widget.chapters)
      if (widget.entity.chapters.contains(c.filename)) c,
  ];
  final _own = TextEditingController();
  bool _all = false;
  DocumentSummary? _chapter;
  int _choice = 0;

  @override
  void initState() {
    super.initState();
    _own.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  MomentsKey _keyFor(DocumentSummary chapter) =>
      (projectId: widget.projectId, entityId: widget.entity.id, chapterId: chapter.id);

  void _pick(DocumentSummary chapter) => setState(() {
    _chapter = chapter;
    _choice = 0;
    _own.clear();
  });

  @override
  Widget build(BuildContext context) {
    final name = titleCase(widget.entity.name);
    final total = widget.chapters.length;
    final listed = _all || _here.isEmpty ? widget.chapters : _here;
    final chapter = _chapter;
    final moments = chapter == null ? null : ref.watch(chapterMomentsProvider(_keyFor(chapter)));
    final words = _own.text.trim();
    final moment = words.isNotEmpty ? null : moments?.value?.elementAtOrNull(_choice);
    final ChapterDraw? draw = switch ((chapter, moment)) {
      (final c?, final m?) => ChapterDraw.ofMoment(m, c.id),
      (final c?, null) when words.isNotEmpty => ChapterDraw.ofWords(
        words,
        name: name,
        looks: widget.looks,
        chapterId: c.id,
      ),
      _ => null,
    };
    final portrait = likenessOf(widget.entity) != null
        ? seriesAssetUrl(widget.seriesId, widget.entity.imageAssetId)
        : null;

    final body = <Widget>[
      if (total == 0)
        Text('This project has no chapters yet.', style: DsStyle.prose(DsText.prose, color: Ds.mid))
      else if (chapter == null) ...[
        UiText(identical(listed, _here) ? 'Chapters $name is in' : 'Every chapter', step: DsText.ui, color: Ds.mid),
        const SizedBox(height: 10),
        for (final (i, c) in listed.indexed)
          _ChapterRow(number: widget.chapters.indexOf(c) + 1, label: c.label, onPressed: () => _pick(c), first: i == 0),
        if (_here.isNotEmpty && _here.length < total) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: GkButton(
              label: _all ? 'Only the ones $name is in' : 'All $total chapters',
              variant: ButtonVariant.outline,
              onPressed: () => setState(() => _all = !_all),
            ),
          ),
        ],
      ] else ...[
        Row(
          children: [
            Expanded(
              child: Text(
                chapter.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.prose(DsText.prose, color: Ds.hi, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 12),
            GkButton(
              label: 'Chapters',
              variant: ButtonVariant.outline,
              leading: Icon(LucideIcons.chevronLeft, size: 16, color: Ds.soft),
              onPressed: () => setState(() => _chapter = null),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          moments!.isLoading ? 'Reading the chapter…' : 'Which moment?',
          style: DsStyle.prose(const DsStep(20, 26), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 12),
        if (moments.isLoading)
          for (var i = 0; i < 3; i++) const Padding(padding: EdgeInsets.only(bottom: 12), child: _MomentPlaceholder())
        else if (moments.hasError)
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              UiText("The chapter couldn't be read just now.", step: DsText.ui, color: Ds.mid),
              GkButton(
                label: 'Try again',
                variant: ButtonVariant.outline,
                onPressed: () => ref.invalidate(chapterMomentsProvider(_keyFor(chapter))),
              ),
            ],
          )
        else if (moments.value?.isEmpty ?? false)
          UiText('Nothing is written in this chapter yet.', step: DsText.ui, color: Ds.mid)
        else
          for (final (i, option) in (moments.value ?? const <ChapterMoment>[]).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MomentRow(
                moment: option,
                chosen: words.isEmpty && i == _choice,
                onChoose: () => setState(() {
                  _choice = i;
                  _own.clear();
                }),
              ),
            ),
        GkField(
          controller: _own,
          placeholder: 'Or say what to draw from this chapter',
          minLines: 2,
          maxLines: 4,
          maxLength: 1500,
        ),
      ],
    ];

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow("For $name's album"),
                        const SizedBox(height: 4),
                        BrandTitle('Draw from a chapter'),
                      ],
                    ),
                  ),
                  Press(
                    onPressed: () => Navigator.of(context).pop(),
                    semanticLabel: 'Close',
                    builder: (context, pressed) => Container(
                      width: DsGeom.row,
                      height: DsGeom.row,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pressed ? Ds.veil : const Color(0x00000000),
                        borderRadius: BorderRadius.circular(DsGeom.radius),
                      ),
                      child: Icon(LucideIcons.x, size: 22, color: Ds.hi),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), children: body),
            ),
            if (chapter != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    if (portrait != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          portrait,
                          width: 34,
                          height: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, _) => const SizedBox(width: 34, height: 42),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: UiText(
                          "$name's portrait goes along, so the face stays the same.",
                          step: DsText.ui,
                          color: Ds.mid,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ] else
                      const Spacer(),
                    GkButton(
                      label: 'Draw it',
                      disabled: draw == null,
                      leading: Icon(LucideIcons.penLine, size: 16, color: Ds.accent),
                      onPressed: () => Navigator.of(context).pop(draw),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.number, required this.label, required this.onPressed, required this.first});
  final int number;
  final String label;
  final VoidCallback onPressed;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : 4),
    child: Press(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: pressed ? Ds.veilHi : Ds.veil,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$number',
                style: DsStyle.ui(
                  DsText.body,
                  color: Ds.low,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(DsText.body, color: Ds.hi),
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 16, color: Ds.low),
          ],
        ),
      ),
    ),
  );
}

/// A moment's place while the chapter is read: it breathes, unless the
/// platform asks for less motion.
class _MomentPlaceholder extends StatefulWidget {
  const _MomentPlaceholder();

  @override
  State<_MomentPlaceholder> createState() => _MomentPlaceholderState();
}

class _MomentPlaceholderState extends State<_MomentPlaceholder> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 1, end: 0.5).animate(_pulse),
    child: Container(
      height: 60,
      decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
    ),
  );
}
