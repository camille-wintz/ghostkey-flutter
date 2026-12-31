import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../server/bible/api.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/press.dart';
import '../../veil/entity_brief.dart';
import '../../veil/quick_facts.dart';
import '../../veil/roster.dart';
import '../veil/cast_card.dart';
import '../veil/dossier_glance.dart';
import 'dossier_body.dart';
import 'dossier_quick.dart';
import 'entity_dossier_state.dart';
import 'providers.dart';

/// One name from the chapter, opened. What the desk's card beside a chapter
/// shows comes first — the card, who or what it is, where the story left it, a
/// character's GMC or the facts of anything else — and the whole dossier reads
/// on under it.
///
/// Opening it runs nothing that costs credits: a card with nothing on it is
/// filled by the update, as on the desk.
class EntityDossierPane extends ConsumerStatefulWidget {
  const EntityDossierPane({
    super.key,
    required this.projectId,
    required this.documentId,
    required this.entity,
    required this.onOpenVeil,
  });
  final String projectId;

  /// The chapter being written: what "last time" is before.
  final String documentId;
  final BibleEntity entity;
  final VoidCallback onOpenVeil;

  @override
  ConsumerState<EntityDossierPane> createState() => _EntityDossierPaneState();
}

class _EntityDossierPaneState extends ConsumerState<EntityDossierPane> {
  late final EntityDossierState _state = EntityDossierState(
    projectId: widget.projectId,
    entityKey: widget.entity.key,
    probe: () => ref.read(dossiersProvider(widget.projectId).future),
    onFresh: () => ref
      ..invalidate(dossiersProvider(widget.projectId))
      ..invalidate(bibleProvider(widget.projectId)),
  );

  late final EntityBriefState _brief = EntityBriefState(
    read: () => readEntityBrief(widget.projectId, widget.entity.id, widget.documentId),
    write: ({required refresh}) =>
        writeEntityBrief(widget.projectId, widget.entity.id, widget.documentId, refresh: refresh),
  );

  @override
  void initState() {
    super.initState();
    _state.open();
    _brief.open();
    // A run that lands rewrites the card's text, and its line is made from it.
    ref.listenManual(
      bibleProvider(widget.projectId).select((b) => b.value?.entities.where(_same).firstOrNull?.notes),
      (prev, next) {
        if (prev != null && next != null && prev != next) _brief.reread();
      },
    );
  }

  @override
  void dispose() {
    _state.dispose();
    _brief.dispose();
    super.dispose();
  }

  bool _same(BibleEntity e) => e.id == widget.entity.id;

  /// Rewriting over text the card already holds replaces the author's own
  /// words, so it asks first and sends `fill`; an empty text is filled by any
  /// run.
  Future<void> _rewrite(String notes) async {
    if (notes.trim().isEmpty) return _state.build(force: true);
    final ok = await showConfirmSheet(
      context,
      eyebrow: 'Dossier',
      title: 'Replace the dossier?',
      message: 'This writes a fresh dossier from the book. Your own changes to it will be lost.',
      confirmLabel: 'Replace',
      destructive: true,
    );
    if (ok && mounted) await _state.build(force: true, fill: true);
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(capabilityProvider('mara.entity_dossier'));
    final bible = ref.watch(bibleProvider(widget.projectId)).value;
    // The card as the bible holds it now: a run that lands rewrites its
    // dossier text, and the entity this pane was opened with is a snapshot.
    final entity = bible?.entities.where(_same).firstOrNull ?? widget.entity;
    final name = titleCase(entity.name);
    final hasText = entity.notes.trim().isNotEmpty;
    // The book has passages to write it from, and the plan writes them.
    final canBuild = capability.granted && entity.mentionCount > 0;
    return ListenableBuilder(
      listenable: Listenable.merge([_state, _brief]),
      builder: (context, _) {
        final dossier = _state.dossier;
        final building = _state.building;
        final probing = _state.probing;
        final error = _state.error;
        final brief = _brief.brief;
        final glance = dossier?.glance ?? const <DossierGlanceItem>[];
        final gmc = quickGmc(entity, glance);
        final facts = quickFacts(entity, glance);
        final rest = glanceRest(entity, glance);
        final character = entity.type == BibleEntityType.character;
        // A place's or a term's facts come with its prose, so one the author
        // wrote about by hand has none to wait for.
        final blank = gmc.isEmpty && facts.isEmpty && (character || !hasText);
        final canFill = blank && canBuild && !probing;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 104,
                    child: CastCard(
                      entity: entity,
                      seriesId: bible?.seriesId,
                      deck: bible?.cardSet ?? CardSet.mystic,
                      tilt: -0.05,
                      showName: false,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        Text(name, style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
                        if (brief != null && brief.who.isNotEmpty)
                          QuickLine(brief.who)
                        else if (_brief.reading && hasText)
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [QuickWaiting(), QuickWaiting(width: 0.66)],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (brief != null && QuickLastSeen.hasContent(brief.lastSeen, reading: _brief.reading))
                QuickLastSeen(type: entity.type, lastSeen: brief.lastSeen, reading: _brief.reading),
              if (_brief.failed && error == null)
                Text(
                  "The book couldn't be read just now. Try the update again.",
                  style: DsStyle.ui(DsText.ui, color: Ds.low),
                ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (gmc.isNotEmpty) QuickGmc(rows: gmc),
                    if (facts.isNotEmpty) QuickFacts(facts: facts),
                    if (blank && probing) const QuickWaiting(),
                    if (blank && !probing)
                      QuickLine(switch ((character, building)) {
                        (true, true) => 'Reading the book for what they want…',
                        (true, false) => 'No goal, motivation or conflict yet.',
                        (false, true) => 'Reading the book for what it says…',
                        (false, false) => 'Nothing written about it yet.',
                      }),
                    if (building)
                      Row(
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _state.progress ?? 'Reading the mentions…',
                              style: DsStyle.ui(DsText.body, color: Ds.mid),
                            ),
                          ),
                        ],
                      ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 16,
                      children: [
                        if (!building && (!_brief.outside || canFill))
                          _TextButton(
                            label: _brief.reading ? 'Reading the manuscript…' : 'Update from the manuscript',
                            color: Ds.accent,
                            onPressed: _brief.reading
                                ? null
                                : () {
                                    _brief.refresh();
                                    // A card with nothing at its foot is
                                    // filled by the same press.
                                    if (canFill) _state.write(hasText: hasText);
                                  },
                          ),
                        _TextButton(label: 'Open in Veil', color: Ds.mid, onPressed: widget.onOpenVeil),
                      ],
                    ),
                  ],
                ),
              ),
              if (dossier != null && dossier.stale && !building) _StaleNotice(onPressed: () => _state.build()),
              if (error != null && !building)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Text(error, style: DsStyle.ui(DsText.body, color: Ds.mid)),
                    if (capability.granted)
                      GkButton(label: 'Try again', onPressed: () => _state.write(hasText: hasText)),
                  ],
                ),
              if (!capability.granted && dossier == null)
                Text(
                  '${capability.label ?? 'Entity dossiers'}'
                  '${capability.requiredPlan != null ? ' is part of ${planName(capability.requiredPlan!)}.' : ' is not part of your plan.'}',
                  style: DsStyle.ui(DsText.ui, color: Ds.faint),
                ),
              if (canBuild && !blank && dossier == null && !building && !probing && error == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GkButton(
                    label: 'Write the dossier',
                    variant: ButtonVariant.outline,
                    onPressed: () => _state.write(hasText: hasText),
                  ),
                ),
              if (rest.isNotEmpty) DossierGlance(glance: rest),
              if (dossier != null || hasText) DossierBody(dossier: dossier, notes: entity.notes),
              if (dossier != null && capability.granted && !building && !dossier.stale)
                Press(
                  onPressed: () => _rewrite(entity.notes),
                  semanticLabel: 'Rewrite this dossier from the current manuscript',
                  builder: (context, pressed) => Opacity(
                    opacity: pressed ? 0.6 : 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.rotateCcw, size: 13, color: Ds.faint),
                        const SizedBox(width: 8),
                        Text('Rewrite the whole dossier', style: DsStyle.ui(DsText.ui, color: Ds.faint)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One of the quick facts' two actions: a word, at a thumb's height.
class _TextButton extends StatelessWidget {
  const _TextButton({required this.label, required this.color, required this.onPressed});
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Opacity(
      opacity: pressed ? 0.6 : 1,
      child: SizedBox(
        height: DsGeom.row,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: DsStyle.ui(DsText.ui, color: onPressed == null ? Ds.low : color, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A chapter the dossier read has changed since, and the run that reads it.
class _StaleNotice extends StatelessWidget {
  const _StaleNotice({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: 'Bring this dossier up to date',
    builder: (context, pressed) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Ds.attentionMix(25)),
        borderRadius: BorderRadius.circular(DsGeom.radius),
        color: Ds.attentionMix(pressed ? 12 : 6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'A chapter this read has changed since it was written.',
              style: DsStyle.ui(DsText.ui, color: Ds.attention300),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'UPDATE',
            style: DsStyle.ui(
              DsText.ui,
              color: Ds.attention,
              weight: FontWeight.w600,
              tracking: DsTracking.control,
            ),
          ),
        ],
      ),
    ),
  );
}
