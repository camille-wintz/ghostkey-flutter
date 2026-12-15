import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/field.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import '../../veil/entity_writes.dart';
import '../../veil/roster.dart';
import '../../veil/ties.dart';
import 'cast_card.dart';
import 'interview_controls.dart';

/// How many cards not tied yet the beat lays out — the people first.
const _offered = 12;

/// The ties beat: the other cards laid out small, four across. Pressing one
/// ties it and lights it gold; each tied card then gets a line for what the
/// two are to each other. Saved as it is pressed and typed, through the
/// card's ties. The desk's `BibleInterviewTies`.
class InterviewTies extends ConsumerStatefulWidget {
  const InterviewTies({
    super.key,
    required this.interview,
    required this.moves,
    required this.projectId,
    required this.entity,
    required this.entities,
    required this.dossierTies,
    required this.seriesId,
    this.deck = CardSet.mystic,
  });

  final EntityInterview interview;
  final InterviewMoves moves;
  final String projectId;
  final BibleEntity entity;
  final List<BibleEntity> entities;
  final List<DossierTie> dossierTies;
  final String? seriesId;
  final CardSet deck;

  @override
  ConsumerState<InterviewTies> createState() => _InterviewTiesState();
}

class _InterviewTiesState extends ConsumerState<InterviewTies> {
  bool _saving = false;
  bool _failed = false;
  final _relations = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final c in _relations.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<ResolvedTie> get _ties => resolveTies(widget.entity, widget.dossierTies, widget.entities);

  /// Every edit writes the whole list, off the card as the server last
  /// answered it.
  Future<void> _write(List<BibleEntityTie> next) async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await editEntity(ref, widget.projectId, widget.entity.id, ties: next);
    } catch (e) {
      debugPrint('[veil:interview] tie save failed: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _add(BibleEntity other) => _write([...tiesToWrite(_ties), BibleEntityTie(entityId: other.id, relation: '')]);

  void _remove(BibleEntity other) => _write([
    for (final t in tiesToWrite(_ties))
      if (t.entityId != other.id) t,
  ]);

  void _relabel(String entityId, String relation) {
    final ties = _ties;
    final now = ties.where((t) => t.entity.id == entityId).firstOrNull;
    if (now == null || now.relation == relation.trim()) return;
    _write([
      for (final t in ties)
        BibleEntityTie(entityId: t.entity.id, relation: t.entity.id == entityId ? relation.trim() : t.relation),
    ]);
  }

  TextEditingController _relationFor(ResolvedTie tie) =>
      _relations.putIfAbsent(tie.entity.id, () => TextEditingController(text: tie.relation));

  @override
  Widget build(BuildContext context) {
    final ties = _ties;
    final name = titleCase(widget.entity.name);
    final offered =
        (tieCandidates(widget.entity, ties, widget.entities)..sort(
              (a, b) => (b.type == BibleEntityType.character ? 1 : 0) - (a.type == BibleEntityType.character ? 1 : 0),
            ))
            .take(_offered)
            .toList();
    final cards = [
      for (final t in ties) (entity: t.entity, picked: true),
      for (final e in offered) (entity: e, picked: false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 10,
          childAspectRatio: 0.45,
          children: [
            for (final c in cards)
              _TieCard(
                entity: c.entity,
                seriesId: widget.seriesId,
                deck: widget.deck,
                picked: c.picked,
                disabled: _saving,
                onPress: () => c.picked ? _remove(c.entity) : _add(c.entity),
              ),
          ],
        ),
        if (ties.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (final tie in ties) ...[
            Text(titleCase(tie.entity.name), style: DsStyle.prose(DsText.body, weight: FontWeight.w500)),
            const SizedBox(height: 6),
            Focus(
              onFocusChange: (focused) {
                if (!focused) _relabel(tie.entity.id, _relationFor(tie).text);
              },
              child: Semantics(
                label: 'What ${titleCase(tie.entity.name)} is to $name',
                child: GkField(controller: _relationFor(tie), placeholder: 'What are they to each other?'),
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
        if (_failed) UiText("That tie didn't save. Try again.", step: DsText.ui, color: Ds.destructive),
        const SizedBox(height: 18),
        InterviewControls(
          interview: widget.interview,
          moves: widget.moves,
          skippable: false,
          primary: 'Next',
          onPrimary: () {
            FocusScope.of(context).unfocus();
            widget.moves.advance(done: ties.isNotEmpty);
          },
        ),
      ],
    );
  }
}

/// Another card, small, as something to pick: its portrait or its back,
/// dimmed until picked, lit gold with a tick once it is.
class _TieCard extends StatelessWidget {
  const _TieCard({
    required this.entity,
    required this.seriesId,
    required this.deck,
    required this.picked,
    required this.disabled,
    required this.onPress,
  });

  final BibleEntity entity;
  final String? seriesId;
  final CardSet deck;
  final bool picked;
  final bool disabled;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: picked,
    child: Press(
      onPressed: disabled ? null : onPress,
      semanticLabel: titleCase(entity.name),
      builder: (context, pressed) => Column(
        children: [
          AnimatedOpacity(
            duration: DsMotion.duration,
            opacity: picked || pressed ? 1 : 0.7,
            child: Stack(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: picked ? [BoxShadow(color: Ds.cardGoldMix(55), blurRadius: 18)] : null,
                  ),
                  child: CastCard(entity: entity, seriesId: seriesId, deck: deck, showName: false),
                ),
                if (picked)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(color: Ds.cardGold, shape: BoxShape.circle),
                      child: Icon(LucideIcons.check, size: 13, color: Ds.card),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            titleCase(entity.name),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: DsStyle.ui(DsText.eyebrow, color: picked ? Ds.hi : Ds.mid),
          ),
        ],
      ),
    ),
  );
}
