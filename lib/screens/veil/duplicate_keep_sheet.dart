import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/button.dart';
import '../../ui/notice_modal.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import '../../veil/duplicates.dart';
import '../../veil/language/glossary.dart';
import '../../veil/roster.dart';

/// The yes before one card is kept and the other deleted, naming what goes. It
/// stays up while the merge runs, and says so there if it did not land.
/// Resolves true once the merge has.
Future<bool> showDuplicateKeepSheet(
  BuildContext context, {
  required String projectId,
  required BibleEntity keep,
  required BibleEntity drop,
  required int ties,
}) async {
  final kept = await showGkSheet<bool>(
    context,
    maxHeightFraction: 0.9,
    header: SheetHeader(eyebrow: 'Same card twice', onClose: () => Navigator.of(context).maybePop()),
    builder: (_) => DuplicateKeepBody(projectId: projectId, keep: keep, drop: drop, ties: ties),
  );
  return kept ?? false;
}

class DuplicateKeepBody extends ConsumerStatefulWidget {
  const DuplicateKeepBody({
    super.key,
    required this.projectId,
    required this.keep,
    required this.drop,
    required this.ties,
  });
  final String projectId;
  final BibleEntity keep;
  final BibleEntity drop;

  /// How many ties [drop]'s page shows.
  final int ties;

  @override
  ConsumerState<DuplicateKeepBody> createState() => _DuplicateKeepBodyState();
}

class _DuplicateKeepBodyState extends ConsumerState<DuplicateKeepBody> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await keepOneCard(
        ProviderScope.containerOf(context, listen: false),
        widget.projectId,
        keep: widget.keep,
        drop: widget.drop,
      );
      if (!mounted) return;
      // Out of the way first: a busy sheet holds back its own pop.
      setState(() => _busy = false);
      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('[veil:duplicates] merge failed: $e');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = duplicateError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keep = titleCase(widget.keep.name);
    final drop = titleCase(widget.drop.name);
    final words = widget.drop.type == BibleEntityType.language
        ? ref.watch(glossaryProvider((projectId: widget.projectId, entityId: widget.drop.id))).value?.length ??
              unknownWords
        : null;
    final lost = writingLost(widget.drop, ties: widget.ties);
    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Keep $keep?', style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
            const SizedBox(height: 10),
            if (lost.isEmpty)
              UiText('The card $drop goes. No writing is lost with it.', color: Ds.mid)
            else ...[
              UiText('The card $drop goes for good, and with it:', color: Ds.mid),
              const SizedBox(height: 10),
              for (final line in lost) Padding(padding: const EdgeInsets.only(bottom: 6), child: NoticeBullet(line)),
            ],
            const SizedBox(height: 8),
            UiText('What joins $keep: its ${whatJoins(widget.drop, languageWords: words)}.', color: Ds.mid),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              UiText(error, step: DsText.ui, color: Ds.destructive),
            ],
            const SizedBox(height: 20),
            GkButton(
              label: 'Keep this one',
              variant: lost.isEmpty ? ButtonVariant.primary : ButtonVariant.destructive,
              wide: true,
              busy: _busy,
              onPressed: _confirm,
            ),
            const SizedBox(height: 10),
            GkButton(
              label: 'Go back',
              variant: ButtonVariant.outline,
              wide: true,
              disabled: _busy,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
