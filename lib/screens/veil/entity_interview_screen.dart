import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../server/providers.dart';
import '../../ui/room_back_button.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import '../../veil/providers.dart';
import '../../veil/roster.dart';
import 'interview_ask.dart';
import 'interview_card_sheet.dart';
import 'interview_controls.dart';
import 'interview_fork.dart';
import 'interview_rounds.dart';

/// The card interview as a screen of its own: what the sitting is at — a
/// question, the fork a guided sitting ends on, or the rounds to pick from —
/// and the card filling in below as each answer is filed. A card nobody has
/// written on opens on the guided sitting; one with words on it opens on the
/// rounds. Leaving it any way files a typed answer first; every other answer
/// is already on the card. The desk's `BibleInterviewStage`.
Future<void> openEntityInterview(BuildContext context, {required String projectId, required BibleEntity entity}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntityInterviewScreen(projectId: projectId, entity: entity),
      ),
    );

class EntityInterviewScreen extends ConsumerStatefulWidget {
  const EntityInterviewScreen({super.key, required this.projectId, required this.entity});
  final String projectId;

  /// The card as the interview was opened on it: whether it is fresh decides
  /// the guided sitting. The page draws the card as the bible has it now.
  final BibleEntity entity;

  @override
  ConsumerState<EntityInterviewScreen> createState() => _EntityInterviewScreenState();
}

class _EntityInterviewScreenState extends ConsumerState<EntityInterviewScreen> {
  final _answer = TextEditingController();
  late final _interview = EntityInterview(ref, widget.projectId, widget.entity);
  bool _closing = false;

  late final InterviewMoves _moves = (
    next: () => unawaited(_run(_interview.next(_answer.text))),
    skip: () => unawaited(_run(_interview.next(''))),
    advance: ({required bool done}) => unawaited(_run(_interview.advance(done: done))),
    stop: () => unawaited(_finish()),
    toRounds: () => unawaited(_run(_interview.toRounds(_answer.text))),
  );

  @override
  void initState() {
    super.initState();
    if (_interview.fresh) unawaited(_open());
  }

  /// The guided sitting's first step; a spent count leaves, the app's quota
  /// notice saying why.
  Future<void> _open() async {
    await _interview.begin();
    if (_interview.quotaRefused) _leave();
  }

  @override
  void dispose() {
    _interview.dispose();
    _answer.dispose();
    super.dispose();
  }

  void _leave() {
    if (!mounted || _closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  /// A step that files what was typed clears the field once it lands.
  Future<void> _run(Future<bool> step) async {
    if (await step) _answer.clear();
  }

  Future<void> _finish() async {
    if (_interview.busy || _closing) return;
    if (await _interview.finish(_answer.text)) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final bible = ref.watch(bibleProvider(widget.projectId)).value;
    final entities = bible?.entities ?? const <BibleEntity>[];
    final entity = entities.where((e) => e.id == widget.entity.id).firstOrNull ?? widget.entity;
    final dossier = ref.watch(dossiersProvider(widget.projectId)).value?[entity.key];
    final project = ref.watch(projectProvider(widget.projectId)).value;
    final chapters = project != null ? chaptersInTree(project.chapters) : const <DocumentSummary>[];
    final name = titleCase(entity.name);

    return ListenableBuilder(
      listenable: _interview,
      builder: (context, _) {
        final interview = _interview;
        final place = interview.place;
        final screen = switch (interview.screen) {
          InterviewScreen.fork => InterviewFork(
            interview: interview,
            name: name,
            type: entity.type,
            onMore: _moves.toRounds,
            onDone: _moves.stop,
          ),
          InterviewScreen.rounds => InterviewRounds(
            interview: interview,
            entity: entity,
            glance: dossier?.glance ?? const [],
            onPick: (round) => unawaited(_interview.pick(round)),
            onDone: _moves.stop,
          ),
          InterviewScreen.ask => InterviewAsk(
            interview: interview,
            moves: _moves,
            answer: _answer,
            projectId: widget.projectId,
            entity: entity,
            entities: entities,
            dossierTies: dossier?.ties ?? const [],
            chapters: chapters,
            seriesId: bible?.seriesId,
            deck: bible?.cardSet ?? CardSet.mystic,
          ),
        };
        return PopScope(
          canPop: _closing || (!interview.busy && _answer.text.trim().isEmpty && !interview.drawing),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_finish());
          },
          child: Scaffold(
            backgroundColor: Ds.void_,
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 16, 4),
                    child: Row(
                      children: [
                        RoomBackButton(onPressed: () => unawaited(_finish()), semanticLabel: 'Back to the card'),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Eyebrow('Questions'),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: DsStyle.prose(DsText.body, color: Ds.hi),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (place != null && place.lightBeats.isNotEmpty)
                    _SittingProgress(fraction: interview.ended ? 1 : place.beat / place.lightBeats.length),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(20, 28, 20, 48 + MediaQuery.paddingOf(context).bottom),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
                        screen,
                        const SizedBox(height: 40),
                        InterviewCardSheet(entity: entity, dossier: dossier),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// How far through the guided sitting the author is, as a short lit line
/// under the header.
class _SittingProgress extends StatelessWidget {
  const _SittingProgress({required this.fraction});
  final double fraction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 3,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: Ds.veilHi)),
            TweenAnimationBuilder<double>(
              tween: Tween(end: fraction.clamp(0, 1)),
              duration: DsMotion.duration,
              builder: (context, value, _) => FractionallySizedBox(
                widthFactor: value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Ds.accent,
                    boxShadow: [BoxShadow(color: Ds.accentMix(60), blurRadius: 8)],
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
