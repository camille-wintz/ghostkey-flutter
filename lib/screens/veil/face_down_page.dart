import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../access/capability.dart';
import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../ui/button.dart';
import '../../ui/confirm_sheet.dart';
import '../../ui/notice_modal.dart';
import '../../ui/press.dart';
import '../../ui/room_tab_bar.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../veil/cast.dart';
import '../../veil/dossier_build.dart';
import '../../veil/entity_writes.dart';
import '../../veil/roster.dart';
import 'cast_card.dart';
import 'dossier_run_sheet.dart';
import 'entity_presence.dart';
import 'veil_door.dart';
import 'veil_screen.dart';

/// A card nobody has written about and nobody has drawn — any kind: the card,
/// face-down and leaning, and the three ways to turn it over as doors. Which
/// door leads is the book's length ([leadDoor]); reading the book is one run
/// that fills the whole card, followed in a sheet. Nothing else is on the
/// page — there is nothing yet to edit — but where the book names them, the
/// way to delete a card that should not exist, and the room's own bar. The
/// desk's `BibleEntityFaceDown`.
///
/// A tab pressed here pops the page with the tab's index; the roster moves
/// the room to it.
class FaceDownPage extends ConsumerWidget {
  const FaceDownPage({
    super.key,
    required this.projectId,
    required this.entity,
    required this.seriesId,
    this.deck = CardSet.mystic,
    required this.chapters,
    required this.onWrite,
    required this.onInterview,
    required this.onMore,
  });

  final String projectId;
  final BibleEntity entity;
  final String? seriesId;
  final CardSet deck;

  /// The book's chapters, folders flattened, in reading order.
  final List<DocumentSummary> chapters;
  final VoidCallback onWrite;
  final VoidCallback onInterview;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = (projectId: projectId, key: entity.key);
    final run = ref.watch(dossierBuildProvider(target));
    final capability = ref.watch(capabilityProvider(dossierCapability));
    final canFill = capability.granted && entity.mentionCount > 0 && chapters.isNotEmpty;
    final words = _bookWords(chapters);
    final fillLeads = leadDoor(canFill: canFill, words: words) == CardDoor.fill;
    final name = titleCase(entity.name);

    void fill() {
      if (!run.building) {
        unawaited(ref.read(dossierBuildProvider(target).notifier).start(force: true, fill: true, portrait: true));
      }
      unawaited(showDossierRunSheet(context, target: target, name: name));
    }

    final fillDoor = VeilDoor(
      icon: LucideIcons.bookOpenText,
      primary: fillLeads,
      compact: !fillLeads,
      title: 'Fill from the book',
      text: fillLeads
          ? 'Reads every page that names $name, then writes the dossier and draws the '
                '${entity.type == BibleEntityType.character ? 'portrait' : 'picture'}.'
          : 'Read what the pages say so far.',
      note: fillLeads ? (run.building ? 'Reading now…' : 'One run · about 2 minutes') : null,
      onPressed: fill,
    );
    final interviewDoor = VeilDoor(
      icon: LucideIcons.messagesSquare,
      primary: !fillLeads,
      compact: fillLeads,
      title: 'Start the interview',
      text: fillLeads
          ? 'Answer in your own words.'
          : 'Answer a few questions about $name and the card fills itself in.',
      onPressed: onInterview,
    );

    return Scaffold(
      backgroundColor: Ds.void_,
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(
              label: entity.type == BibleEntityType.character ? 'The cast' : veilTabs[shelfFor(entity.type)].label,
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
                        onOpen: fillLeads ? fill : onInterview,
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
                    fillLeads
                        ? 'Turn the card over and the book tells you the rest.'
                        : 'You know $name better than the pages do, for now. Tell the card the rest.',
                    style: DsStyle.prose(const DsStep(19, 28), color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 26),
                  if (fillLeads) fillDoor else interviewDoor,
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        if (fillLeads) Expanded(child: interviewDoor) else if (canFill) Expanded(child: fillDoor),
                        Expanded(child: _WriteDoor(onPressed: onWrite)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // A Wrap, not a Row: on a narrow phone or a large text size
                  // the two don't fit side by side, and a Row cut the delete.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (chapters.isNotEmpty)
                        GkButton(
                          label: 'In ${entity.chapters.length} of ${chapters.length} chapters',
                          variant: ButtonVariant.outline,
                          leading: Icon(LucideIcons.listOrdered, size: 15, color: Ds.soft),
                          onPressed: () => _showChapters(context),
                        ),
                      GkButton(
                        label: 'Delete card',
                        variant: ButtonVariant.destructive,
                        leading: const Icon(LucideIcons.trash2, size: 15),
                        onPressed: () => _delete(context, ref, name),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: RoomTabBar(tabs: veilTabs, current: shelfFor(entity.type), onSelect: (i) => Navigator.of(context).pop(i)),
    );
  }

  /// Where the book names them, in a sheet over the page.
  void _showChapters(BuildContext context) => unawaited(
    showGkSheet<void>(
      context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: EntityPresence(entity: entity, chapters: chapters),
      ),
    ),
  );

  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final ok = await showConfirmSheet(
      context,
      eyebrow: 'Veil',
      title: 'Delete “$name”?',
      message: "Its dossier goes with it, and this can't be undone.",
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      // The page leaves on its own once the bible no longer holds the card.
      await deleteEntity(ref, projectId, entity.id);
    } catch (e) {
      if (!context.mounted) return;
      unawaited(
        showNoticeModal(
          context,
          eyebrow: 'Veil',
          title: 'The card was not deleted',
          action: 'Got it',
          children: [NoticeText(messageFor(e))],
        ),
      );
    }
  }
}

/// The book's length, or null while any chapter's count is unknown — an
/// unknown length never demotes reading the book.
int? _bookWords(List<DocumentSummary> chapters) {
  var total = 0;
  for (final chapter in chapters) {
    final words = chapter.wordCount;
    if (words == null) return null;
    total += words;
  }
  return total;
}

class _WriteDoor extends StatelessWidget {
  const _WriteDoor({this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => VeilDoor(
    icon: LucideIcons.penLine,
    compact: true,
    title: 'Write the dossier',
    text: 'Start from an empty page.',
    onPressed: onPressed ?? () {},
  );
}

/// The page's top: the way back to the card's shelf, and the card's menu.
class _Header extends StatelessWidget {
  const _Header({required this.label, required this.onBack, required this.onMore});
  final String label;
  final VoidCallback onBack;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
    child: Row(
      children: [
        Press(
          onPressed: onBack,
          semanticLabel: 'Back to $label',
          builder: (context, pressed) => Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Icon(LucideIcons.chevronLeft, size: 20, color: pressed ? Ds.hi : Ds.soft),
                const SizedBox(width: 4),
                Text(label, style: DsStyle.ui(DsText.body, color: pressed ? Ds.hi : Ds.soft)),
              ],
            ),
          ),
        ),
        const Spacer(),
        Press(
          onPressed: onMore,
          semanticLabel: 'More',
          builder: (context, pressed) => Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(LucideIcons.ellipsisVertical, size: 20, color: pressed ? Ds.hi : Ds.soft),
          ),
        ),
      ],
    ),
  );
}
