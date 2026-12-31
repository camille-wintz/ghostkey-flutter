import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/text.dart';
import '../../veil/duplicates.dart';
import '../../veil/language/glossary.dart';
import '../../veil/providers.dart';
import '../../veil/ties.dart';
import 'duplicate_keep_sheet.dart';
import 'duplicate_version.dart';
import 'entity_screen.dart';

/// Both cards, whole, one under the other; the author keeps one. The desk sets
/// them side by side in `BibleDuplicateCompare`. Keeping one deletes the other
/// card's writing, so a sheet says what goes before it is done.
class DuplicateCompareScreen extends ConsumerStatefulWidget {
  const DuplicateCompareScreen({super.key, required this.projectId, required this.pair});
  final String projectId;

  /// As they were when the page opened: a merge takes one off the roster while
  /// this is still on screen.
  final CardPair pair;

  @override
  ConsumerState<DuplicateCompareScreen> createState() => _DuplicateCompareScreenState();
}

class _DuplicateCompareScreenState extends ConsumerState<DuplicateCompareScreen> {
  bool _answering = false;
  String? _error;

  Future<void> _keep(BibleEntity keep, BibleEntity drop) async {
    final kept = await showDuplicateKeepSheet(
      context,
      projectId: widget.projectId,
      keep: keep,
      drop: drop,
      ties: _ties(drop).length,
    );
    if (!kept || !mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => EntityScreen(entityKey: keep.key))),
    );
  }

  Future<void> _different() async {
    setState(() {
      _answering = true;
      _error = null;
    });
    try {
      await keepBothCards(ProviderScope.containerOf(context, listen: false), widget.projectId, widget.pair);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('[veil:duplicates] "different" failed: $e');
      if (mounted) {
        setState(() {
          _answering = false;
          _error = duplicateError(e);
        });
      }
    }
  }

  Dossier? _dossier(BibleEntity entity) => ref.read(dossiersProvider(widget.projectId)).value?[entity.key];

  List<ResolvedTie> _ties(BibleEntity entity) => resolveTies(
    entity,
    _dossier(entity)?.ties ?? const [],
    ref.read(bibleProvider(widget.projectId)).value?.entities ?? const [],
  );

  @override
  Widget build(BuildContext context) {
    final (:a, :b) = widget.pair;
    final seriesId = ref.watch(bibleProvider(widget.projectId)).value?.seriesId;
    ref.watch(dossiersProvider(widget.projectId));

    Widget version(BibleEntity entity, BibleEntity other) => DuplicateVersion(
      key: ValueKey(entity.id),
      entity: entity,
      seriesId: seriesId,
      glance: _dossier(entity)?.glance ?? const [],
      ties: _ties(entity),
      // Held here as well as drawn there, so the sheet can count them.
      words: entity.type == BibleEntityType.language
          ? ref.watch(glossaryProvider((projectId: widget.projectId, entityId: entity.id)))
          : null,
      onRetryWords: () => ref.invalidate(glossaryProvider((projectId: widget.projectId, entityId: entity.id))),
      disabled: _answering,
      onKeep: () => _keep(entity, other),
    );

    return PopScope(
      canPop: !_answering,
      child: Scaffold(
        backgroundColor: Ds.void_,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              RoomTitleBar(
                title: a.type.label,
                line: false,
                backLabel: 'Back to Veil',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 28 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const BrandTitle('Which one do you keep?'),
                      const SizedBox(height: 8),
                      Text(
                        a.type == BibleEntityType.language
                            ? "The other's words, names, chapters and pictures join it. Its dossier goes."
                            : "The other's names, chapters and pictures join it. Its writing goes.",
                        style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                      ),
                      const SizedBox(height: 32),
                      version(a, b),
                      const SizedBox(height: 52),
                      version(b, a),
                      const SizedBox(height: 40),
                      if (_error case final error?) ...[
                        UiText(error, step: DsText.ui, color: Ds.destructive),
                        const SizedBox(height: 12),
                      ],
                      GkButton(
                        label: "They're different after all",
                        variant: ButtonVariant.outline,
                        wide: true,
                        busy: _answering,
                        onPressed: _different,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
