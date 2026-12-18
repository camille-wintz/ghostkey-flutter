import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/field.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import '../../veil/entity_interview.dart';
import '../../veil/providers.dart';
import '../../veil/roster.dart';
import 'entity_pictures.dart';
import 'interview_controls.dart';
import 'interview_fold.dart';

/// The first beat: what the card looks like, said one of two ways — in words,
/// which the portrait is drawn from at once, or as a picture, which becomes
/// the portrait. Two folds, one open at a time. The desk's
/// `BibleInterviewLooks`.
class InterviewLooks extends ConsumerStatefulWidget {
  const InterviewLooks({
    super.key,
    required this.interview,
    required this.moves,
    required this.answer,
    required this.projectId,
    required this.entity,
    required this.seriesId,
  });

  final EntityInterview interview;
  final InterviewMoves moves;
  final TextEditingController answer;
  final String projectId;
  final BibleEntity entity;
  final String? seriesId;

  @override
  ConsumerState<InterviewLooks> createState() => _InterviewLooksState();
}

class _InterviewLooksState extends ConsumerState<InterviewLooks> {
  bool _describing = true;
  bool _uploading = false;

  Future<void> _pick() => editPortrait(
    context,
    ref,
    projectId: widget.projectId,
    entity: widget.entity,
    name: titleCase(widget.entity.name),
    prompt: '',
    onBusy: (busy) => mounted ? setState(() => _uploading = busy) : null,
  );

  @override
  Widget build(BuildContext context) {
    final name = titleCase(widget.entity.name);
    final picture = seriesAssetUrl(widget.seriesId, widget.entity.imageAssetId);
    final place = widget.entity.type == BibleEntityType.place;
    final organization = widget.entity.type == BibleEntityType.organization;
    // A place, a magic system and an organization get a picture, not a portrait of a face.
    final pictured = place || organization || widget.entity.type == BibleEntityType.magic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InterviewFold(
          title: 'Describe $name',
          open: _describing,
          onOpen: () => setState(() => _describing = true),
          child: GkField(
            controller: widget.answer,
            placeholder: place
                ? 'The land around it, its buildings and streets, the light, what catches the eye first'
                : organization
                    ? 'Their colours and emblem, how members dress, the place they gather'
                    : pictured
                    ? 'What it looks like when someone uses it: the light, the colour, the marks it leaves'
                    : widget.entity.type == BibleEntityType.creature
                        ? 'Build and size, skin, fur or scales, eyes, what sets them apart at a glance'
                        : 'Face, build, hair, how they dress and carry themselves',
            enabled: !widget.interview.busy,
            minLines: 4,
            maxLines: 10,
            maxLength: 4000,
          ),
        ),
        const SizedBox(height: 10),
        InterviewFold(
          title: 'Upload a picture',
          open: !_describing,
          onOpen: () => setState(() => _describing = false),
          child: Press(
            onPressed: _uploading ? null : _pick,
            semanticLabel: picture == null ? 'Choose a picture' : 'Change the picture',
            builder: (context, pressed) => Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                color: pressed ? Ds.surf : Ds.veilHi,
                borderRadius: BorderRadius.circular(DsGeom.radius),
              ),
              child: Column(
                children: [
                  if (_uploading)
                    const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  else if (picture != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(picture, width: 84, height: 112, fit: BoxFit.cover),
                    )
                  else
                    Icon(LucideIcons.imagePlus, size: 28, color: Ds.accent300),
                  const SizedBox(height: 12),
                  UiText(
                    picture == null ? 'Tap to choose a picture' : 'Tap to change it',
                    color: Ds.soft,
                    align: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  UiText(pictured ? "It becomes $name's picture." : "It becomes $name's portrait.", step: DsText.ui, color: Ds.low, align: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
        if (widget.interview.error case final error?) ...[
          const SizedBox(height: 12),
          UiText(error, step: DsText.ui, color: Ds.destructive),
        ],
        const SizedBox(height: 22),
        ListenableBuilder(
          listenable: widget.answer,
          builder: (context, _) => _describing
              ? InterviewControls(
                  interview: widget.interview,
                  moves: widget.moves,
                  primary: pictured ? 'Draw the picture' : 'Draw the portrait',
                  onPrimary: widget.moves.next,
                  primaryDisabled: widget.answer.text.trim().isEmpty,
                )
              : InterviewControls(
                  interview: widget.interview,
                  moves: widget.moves,
                  primary: 'Next question',
                  onPrimary: () => widget.moves.advance(done: true),
                  primaryDisabled: picture == null || _uploading,
                ),
        ),
      ],
    );
  }
}
