import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/words.dart';
import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/glossary.dart';
import '../../ui/button.dart';
import '../../ui/text.dart';
import '../../veil/duplicates.dart';
import '../../veil/language/glossary.dart';
import '../../veil/roster.dart';
import '../../veil/ties.dart';
import '../phantom/chat_markdown.dart';
import 'entity_gmc_view.dart';
import 'entity_portrait.dart';
import 'language/word_row.dart';
import 'tie_card.dart';
import 'veil_section.dart';

const _wordsShown = 5;

/// One of two cards being compared: its picture, and everything written on it,
/// since all of it goes if the other is kept. A long dossier or word list
/// opens on its start and unfolds in place.
class DuplicateVersion extends StatefulWidget {
  const DuplicateVersion({
    super.key,
    required this.entity,
    required this.seriesId,
    required this.glance,
    required this.ties,
    required this.words,
    required this.onRetryWords,
    required this.disabled,
    required this.onKeep,
  });

  final BibleEntity entity;
  final String? seriesId;
  final List<DossierGlanceItem> glance;
  final List<ResolvedTie> ties;

  /// A language's words; null for any other kind.
  final AsyncValue<List<GlossaryWord>>? words;
  final VoidCallback onRetryWords;
  final bool disabled;
  final VoidCallback onKeep;

  @override
  State<DuplicateVersion> createState() => _DuplicateVersionState();
}

class _DuplicateVersionState extends State<DuplicateVersion> {
  bool _wholeDossier = false;
  bool _allWords = false;

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final name = titleCase(entity.name);
    final description = entity.description.trim();
    final notes = entity.notes.trim();
    final opening = _wholeDossier ? null : dossierOpening(notes);
    final gmc = entity.type == BibleEntityType.character && EntityGmcView.hasContent(entity, widget.glance);
    final blank = description.isEmpty && notes.isEmpty && !gmc && widget.ties.isEmpty && widget.words == null;

    final bands = [
      if (description.isNotEmpty)
        Text(
          description,
          style: DsStyle.prose(DsText.prose, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
        ),
      if (gmc) EntityGmcView(entity: entity, glance: widget.glance),
      if (notes.isNotEmpty)
        VeilSection(
          title: 'Dossier',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChatMarkdown(opening ?? notes, headings: MarkdownHeadings.large),
              if (opening != null) ...[
                const SizedBox(height: 12),
                GkButton(
                  label: 'Read all ${plural(countWords(notes), 'word')}',
                  variant: ButtonVariant.outline,
                  onPressed: () => setState(() => _wholeDossier = true),
                ),
              ],
            ],
          ),
        ),
      if (widget.ties.isNotEmpty)
        VeilSection(
          title: 'Ties',
          child: Column(
            spacing: 8,
            children: [
              for (final tie in widget.ties)
                TieCard(entity: tie.entity, relation: tie.relation, seriesId: widget.seriesId),
            ],
          ),
        ),
      if (widget.words case final words?) VeilSection(title: 'Its words', child: _words(words)),
      if (blank)
        Text(
          'Nothing written on this one yet.',
          style: DsStyle.prose(DsText.prose, color: Ds.low).copyWith(fontStyle: FontStyle.italic),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 16,
          children: [
            EntityPortrait(seriesId: widget.seriesId, assetId: entity.imageAssetId, initial: name, size: 84),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(name, style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
                  ),
                  UiText(_standing(entity), step: DsText.ui, color: Ds.mid),
                ],
              ),
            ),
          ],
        ),
        for (final band in bands) ...[const SizedBox(height: 22), band],
        const SizedBox(height: 24),
        GkButton(
          label: 'Keep this one',
          semanticLabel: 'Keep $name',
          wide: true,
          disabled: widget.disabled,
          onPressed: widget.onKeep,
        ),
      ],
    );
  }

  static String _standing(BibleEntity entity) {
    final chapters = chaptersAcrossBooks(entity);
    final pictures = picturesOn(entity);
    return [
      chapters == 0 ? 'In no chapter yet' : 'In ${plural(chapters, 'chapter')}',
      if (pictures > 0) plural(pictures, 'picture'),
    ].join(' · ');
  }

  Widget _words(AsyncValue<List<GlossaryWord>> read) {
    final words = read.value;
    if (words == null) {
      return read.hasError
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                UiText(languageError(read.error!), step: DsText.ui, color: Ds.destructive),
                GkButton(label: 'Try again', variant: ButtonVariant.outline, onPressed: widget.onRetryWords),
              ],
            )
          : UiText('Opening…', step: DsText.ui, color: Ds.low);
    }
    if (words.isEmpty) {
      return Text(
        'No words yet.',
        style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
      );
    }
    final folded = !_allWords && words.length > _wordsShown + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        for (final word in folded ? words.take(_wordsShown) : words) WordRow(word: word),
        if (folded)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GkButton(
                label: 'Show all ${words.length} words',
                variant: ButtonVariant.outline,
                onPressed: () => setState(() => _allWords = true),
              ),
            ),
          ),
      ],
    );
  }
}
