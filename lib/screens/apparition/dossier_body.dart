import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../phantom/chat_markdown.dart';

/// A dossier under its quick facts: the card's dossier text
/// ([BibleEntity.notes] — markdown the author and the job both write), what
/// the entity looks like, its ties, and the chapter-by-chapter timeline — in
/// that order, widest answer first. The text stands without a run behind it:
/// the author may have written it by hand.
///
/// Nothing here switches on a label or a section title. Both are chosen to
/// fit the entity (a character is asked what it Wants, a place what it Runs
/// on), so a client that recognised particular ones would be re-imposing the
/// fixed field list the pipeline deliberately doesn't have.
class DossierBody extends StatelessWidget {
  const DossierBody({super.key, required this.dossier, required this.notes});
  final Dossier? dossier;

  /// The card's dossier text.
  final String notes;

  @override
  Widget build(BuildContext context) {
    final dossier = this.dossier;
    if (dossier == null) return notes.trim().isEmpty ? const SizedBox.shrink() : ChatMarkdown(notes.trim());
    final chapters = dossier.chaptersUsed.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notes.trim().isNotEmpty) ...[ChatMarkdown(notes.trim()), const SizedBox(height: 22)],
        if (dossier.appearance.isNotEmpty) ...[
          _Band(title: 'Appearance', child: _Prose(dossier.appearance)),
          const SizedBox(height: 22),
        ],
        if (dossier.ties.isNotEmpty) ...[
          _Band(
            title: 'Ties',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final tie in dossier.ties)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Ds.edge),
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                      color: Ds.surf,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tie.name,
                          style: DsStyle.ui(DsText.ui, color: Ds.hi, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(tie.relation, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (dossier.timeline.isNotEmpty) ...[
          _Band(
            title: 'Chapter by chapter',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in dossier.timeline)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.chapter.replaceAll(RegExp(r'\.md$', caseSensitive: false), ''),
                          style: DsStyle.ui(DsText.ui, color: Ds.faint),
                        ),
                        for (final event in entry.events)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(event, style: DsStyle.ui(DsText.body, color: Ds.soft)),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        // Where it came from, so the author can tell a thin dossier from a
        // thorough one without reading it twice.
        Text(
          'Written from $chapters ${chapters == 1 ? 'chapter' : 'chapters'} of mentions'
          '${dossier.truncated ? ' · some passages trimmed to fit' : ''}',
          style: DsStyle.ui(DsText.eyebrow, color: Ds.faint),
        ),
      ],
    );
  }
}

/// The eyebrow every band in the dossier is titled with.
class _Band extends StatelessWidget {
  const _Band({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title.toUpperCase(), style: DsStyle.eyebrow()),
      const SizedBox(height: 8),
      child,
    ],
  );
}

/// Model-written prose, one paragraph per blank line.
class _Prose extends StatelessWidget {
  const _Prose(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final paragraphs = text.split(RegExp(r'\n{2,}')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paragraphs.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Text(
              paragraphs[i],
              style: DsStyle.prose(DsText.body, color: Ds.soft).copyWith(height: 23 / DsText.body.size),
            ),
          ),
      ],
    );
  }
}
