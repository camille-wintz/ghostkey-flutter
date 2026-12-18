import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../ui/field.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import '../../veil/roster.dart';
import 'interview_chapters.dart';
import 'interview_controls.dart';
import 'interview_dots.dart';
import 'interview_looks.dart';
import 'interview_picks.dart';
import 'interview_ties.dart';

/// A question set large on the page's own light with its number ghosted
/// behind it, nothing boxed around it, and under it whatever answers this
/// step — the author's words, or the step's own control (their looks, their
/// chapters, their ties). A light question is set smaller, with a field to
/// match. The desk's `BibleInterviewAsk`.
class InterviewAsk extends StatelessWidget {
  const InterviewAsk({
    super.key,
    required this.interview,
    required this.moves,
    required this.answer,
    required this.projectId,
    required this.entity,
    required this.entities,
    required this.dossierTies,
    required this.chapters,
    required this.seriesId,
    this.deck = CardSet.mystic,
  });

  final EntityInterview interview;
  final InterviewMoves moves;
  final TextEditingController answer;
  final String projectId;
  final BibleEntity entity;
  final List<BibleEntity> entities;
  final List<DossierTie> dossierTies;
  final List<DocumentSummary> chapters;
  final String? seriesId;
  final CardSet deck;

  @override
  Widget build(BuildContext context) {
    final question = interview.question;
    final place = interview.place;
    final kind = question?.kind ?? InterviewKind.text;
    final light = question?.light ?? false;
    final name = titleCase(entity.name);
    final n = place != null ? place.beat + 1 : interview.trail.length + 1;
    final parts = place?.parts ?? 1;
    // The steps that are controls are worded here: the server's words for
    // them are only a fallback.
    final words = switch (kind) {
      InterviewKind.appearance => 'What does $name look like?',
      InterviewKind.chapters => 'Which chapters is $name in?',
      InterviewKind.ties => 'Who is $name tied to?',
      InterviewKind.text => question?.question ?? (interview.busy ? 'Thinking of a question…' : ''),
    };
    final heading = kind == InterviewKind.text ? question?.heading : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: -40,
              right: -8,
              child: ExcludeSemantics(
                child: Text('$n', style: DsStyle.prose(const DsStep(180, 180), color: Ds.accentMix(9))),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Eyebrow(
                      light
                          ? 'A lighter one'
                          : parts > 1
                          ? 'Question $n · ${place!.part} of $parts'
                          : 'Question $n',
                      color: Ds.accent300,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InterviewDots(trail: interview.trail, place: place),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(
                    words,
                    style: DsStyle.prose(
                      light ? const DsStep(24, 31) : const DsStep(30, 37),
                      weight: FontWeight.w500,
                      color: Ds.hi,
                    ),
                  ),
                ),
                if (light || (heading != null && heading.isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  Text(
                    light ? 'One line is plenty.' : 'Files under $heading',
                    style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 26),
        switch (kind) {
          InterviewKind.appearance => InterviewLooks(
            interview: interview,
            moves: moves,
            answer: answer,
            projectId: projectId,
            entity: entity,
            seriesId: seriesId,
          ),
          InterviewKind.chapters => InterviewChapters(
            interview: interview,
            moves: moves,
            projectId: projectId,
            entity: entity,
            chapters: chapters,
          ),
          InterviewKind.ties => InterviewTies(
            interview: interview,
            moves: moves,
            projectId: projectId,
            entity: entity,
            entities: entities,
            dossierTies: dossierTies,
            seriesId: seriesId,
            deck: deck,
          ),
          InterviewKind.text => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (question?.picks case final picks? when picks.isNotEmpty) ...[
                InterviewPicks(picks: picks, answer: answer, enabled: !interview.busy),
                const SizedBox(height: 14),
              ],
              GkField(
                controller: answer,
                placeholder: 'Your answer, in your words',
                autofocus: true,
                enabled: question != null && !interview.busy,
                minLines: light ? 2 : 4,
                maxLines: light ? 4 : 12,
                maxLength: 4000,
              ),
              if (interview.error case final error?) ...[
                const SizedBox(height: 12),
                UiText(error, step: DsText.ui, color: Ds.destructive),
              ],
              const SizedBox(height: 18),
              InterviewControls(
                interview: interview,
                moves: moves,
                primary: 'Next question',
                onPrimary: moves.next,
                primaryDisabled: question == null,
              ),
            ],
          ),
        },
      ],
    );
  }
}
