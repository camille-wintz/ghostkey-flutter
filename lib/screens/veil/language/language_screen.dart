import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../access/capability.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/bible.dart';
import '../../../server/dto/glossary.dart';
import '../../../server/dto/projects.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/state_screen.dart';
import '../../../veil/dossier_build.dart';
import '../../../veil/entity_writes.dart';
import '../../../veil/language/glossary.dart';
import '../../../veil/language/word_list.dart';
import '../../../veil/roster.dart';
import '../dossier_editor_screen.dart';
import '../dossier_run_sheet.dart';
import '../entity_header.dart';
import '../veil_header.dart';
import 'language_face.dart';
import 'language_face_down.dart';
import 'language_rules_band.dart';
import 'language_words_band.dart';
import 'word_list_screen.dart';
import 'word_sheet.dart';

/// A language card, which has a page of its own as on the desk
/// (`LanguagePage`), in one column: a word of it where another card has its
/// portrait, its name, how it works (the card's dossier text), then its
/// words. Reading, nothing on it changes the card; editing, each half carries
/// its own ways to change it, one of them being to make it from the other.
/// Empty, it is face-down with its own doors.
///
/// Fields save from their sheets and screens, so Done only goes back to
/// reading. The phone web's `language/LanguageScreen.tsx`.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({
    super.key,
    required this.projectId,
    required this.entity,
    required this.seriesId,
    required this.deck,
    required this.chapters,
    required this.onInterview,
    required this.onMore,
  });

  final String projectId;
  final BibleEntity entity;
  final String? seriesId;
  final CardSet deck;

  /// The book's chapters, folders flattened, in reading order.
  final List<DocumentSummary> chapters;
  final VoidCallback onInterview;

  /// The card's own actions: rename, hide.
  final VoidCallback onMore;

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  bool _editing = false;

  LanguageTarget get _target => (projectId: widget.projectId, entityId: widget.entity.id);
  DossierTarget get _run => (projectId: widget.projectId, key: widget.entity.key);
  String get _name => titleCase(widget.entity.name);

  void _edit() => setState(() => _editing = true);

  void _addWord() => unawaited(showWordSheet(context, target: _target, name: _name));

  void _openWord(GlossaryWord word) => unawaited(showWordSheet(context, target: _target, name: _name, word: word));

  void _openList() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WordListScreen(target: _target, name: _name),
      ),
    ),
  );

  void _openRules() => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DossierEditorScreen(
          name: _name,
          eyebrow: 'How it works',
          placeholder: 'How it sounds, how its words are built, its grammar, how it is written.',
          initial: widget.entity.notes,
          onSave: (value) => editEntity(ref, widget.projectId, widget.entity.id, notes: value),
        ),
      ),
    ),
  );

  /// One run fills both halves: how it works, and the words the pages use. It
  /// draws no picture, since a language has no face. Replacing the author's
  /// text asks first.
  Future<void> _fill() async {
    if (!ref.read(dossierBuildProvider(_run)).building) {
      if (widget.entity.notes.trim().isNotEmpty) {
        final ok = await showConfirmSheet(
          context,
          eyebrow: 'How it works',
          title: 'Replace the rules?',
          message: 'This writes fresh rules from the book. Your own changes to them will be lost. Your words are kept.',
          confirmLabel: 'Replace',
          destructive: true,
        );
        if (!ok || !mounted) return;
      }
      unawaited(ref.read(dossierBuildProvider(_run).notifier).start(force: true, fill: true, portrait: false));
    }
    unawaited(showDossierRunSheet(context, target: _run, name: _name));
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.entity;
    final glossary = ref.watch(glossaryProvider(_target));
    // Held for the page's life: words that came back were paid for.
    ref.watch(wordListProvider(_target));
    final run = ref.watch(dossierBuildProvider(_run));
    final capability = ref.watch(capabilityProvider(dossierCapability));
    // The run files words as well as prose: read them again when it ends.
    ref.listen(dossierBuildProvider(_run), (before, after) {
      if ((before?.building ?? false) && !after.building) ref.invalidate(glossaryProvider(_target));
    });

    if (glossary.isLoading && !glossary.hasValue && !glossary.hasError) {
      return const StateScreen(spinner: true, message: 'Opening…');
    }

    final words = glossary.value ?? const <GlossaryWord>[];
    final canFill = capability.granted && entity.mentionCount > 0 && widget.chapters.isNotEmpty;
    // A list that did not load is not an empty language.
    if (!_editing && glossary.hasValue && words.isEmpty && entity.notes.trim().isEmpty) {
      return LanguageFaceDown(
        projectId: widget.projectId,
        entity: entity,
        seriesId: widget.seriesId,
        deck: widget.deck,
        chapters: widget.chapters,
        canFill: canFill,
        filling: run.building,
        onFill: _fill,
        onWords: () {
          _edit();
          _addWord();
        },
        onRules: () {
          _edit();
          _openRules();
        },
        onMore: widget.onMore,
      );
    }

    const gap = SliverToBoxAdapter(child: SizedBox(height: 36));
    // Back while editing returns to the page in reading mode, not to the list.
    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _editing = false);
      },
      child: Scaffold(
        backgroundColor: Ds.void_,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              VeilHeader(
                onBack: () => Navigator.of(context).maybePop(),
                editing: _editing,
                onEdit: _edit,
                onDone: () => setState(() => _editing = false),
                onMore: widget.onMore,
              ),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 96 + MediaQuery.paddingOf(context).bottom),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (!_editing && words.isNotEmpty) ...[
                            SliverToBoxAdapter(
                              child: LanguageFace(name: _name, word: words.first, count: words.length),
                            ),
                            const SliverToBoxAdapter(child: SizedBox(height: 28)),
                          ],
                          SliverToBoxAdapter(
                            child: EntityHeader(entity: entity, editing: _editing),
                          ),
                          gap,
                          SliverToBoxAdapter(
                            child: LanguageRulesBand(
                              target: _target,
                              notes: entity.notes,
                              words: words.length,
                              editing: _editing,
                              filling: run.building,
                              onEdit: _openRules,
                              onInterview: widget.onInterview,
                              onFill: canFill ? _fill : null,
                            ),
                          ),
                          gap,
                          LanguageWordsBand(
                            words: words,
                            error: glossary.hasValue ? null : glossary.error,
                            hasRules: entity.notes.trim().isNotEmpty,
                            editing: _editing,
                            onRetry: () => ref.invalidate(glossaryProvider(_target)),
                            onAdd: _addWord,
                            onList: _openList,
                            onOpen: _openWord,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
