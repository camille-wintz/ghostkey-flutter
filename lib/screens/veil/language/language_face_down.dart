import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/bible.dart';
import '../../../server/dto/projects.dart';
import '../../../ui/button.dart';
import '../../../ui/text.dart';
import '../../../veil/cast.dart';
import '../../../veil/roster.dart';
import '../cast_card.dart';
import '../face_down_page.dart';
import '../veil_door.dart';

/// An empty language: the face-down card of every other kind with a
/// language's own doors, the desk's `LanguageDoors` in one step: read it from
/// the book, start with its words, or start with how it works.
class LanguageFaceDown extends ConsumerWidget {
  const LanguageFaceDown({
    super.key,
    required this.projectId,
    required this.entity,
    required this.seriesId,
    required this.deck,
    required this.chapters,
    required this.canFill,
    required this.filling,
    required this.onFill,
    required this.onWords,
    required this.onRules,
    required this.onMore,
  });

  final String projectId;
  final BibleEntity entity;
  final String? seriesId;
  final CardSet deck;
  final List<DocumentSummary> chapters;
  final bool canFill;
  final bool filling;
  final VoidCallback onFill;
  final VoidCallback onWords;
  final VoidCallback onRules;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = titleCase(entity.name);
    final fillLeads = leadDoor(canFill: canFill, words: bookWords(chapters)) == CardDoor.fill;
    final fillDoor = VeilDoor(
      icon: LucideIcons.bookOpenText,
      primary: fillLeads,
      compact: !fillLeads,
      title: 'Fill from the book',
      text: fillLeads
          ? 'Reads every page that names $name, then writes down how it works and the words it uses.'
          : 'Read what the pages say so far.',
      note: fillLeads && filling ? 'Reading now…' : null,
      onPressed: onFill,
    );
    final wordsDoor = VeilDoor(
      icon: LucideIcons.listPlus,
      primary: !fillLeads,
      compact: fillLeads,
      title: 'Fill the glossary',
      text: fillLeads
          ? 'Start with its words.'
          : 'Write the words you already have. The rules can be read off them.',
      onPressed: onWords,
    );

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            FaceDownHeader(
              label: entity.type.plural,
              onBack: () => Navigator.of(context).maybePop(),
              onMore: onMore,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + MediaQuery.paddingOf(context).bottom),
                children: [
                  Center(
                    child: SizedBox(
                      width: 176,
                      child: CastCard(
                        entity: entity,
                        seriesId: seriesId,
                        deck: deck,
                        tilt: -0.05,
                        lit: true,
                        plate: const DsStep(17, 22),
                        onOpen: fillLeads ? onFill : onWords,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: UiText('Tap the card to turn it over', step: DsText.ui, color: Ds.low),
                  ),
                  const SizedBox(height: 26),
                  BrandTitle(name, size: BrandTitleSize.hero),
                  const SizedBox(height: 10),
                  Text(
                    'A language of your world: how it sounds and works, and the words it has.',
                    style: DsStyle.prose(const DsStep(19, 28), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 26),
                  if (fillLeads) fillDoor else wordsDoor,
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        if (fillLeads) Expanded(child: wordsDoor) else if (canFill) Expanded(child: fillDoor),
                        Expanded(
                          child: VeilDoor(
                            icon: LucideIcons.penLine,
                            compact: true,
                            title: 'Describe the language',
                            text: 'Say how it sounds and works. Words can be made from it.',
                            onPressed: onRules,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GkButton(
                      label: 'Delete card',
                      variant: ButtonVariant.destructive,
                      leading: const Icon(LucideIcons.trash2, size: 15),
                      onPressed: () => unawaited(confirmDeleteCard(context, ref, projectId, entity)),
                    ),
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
