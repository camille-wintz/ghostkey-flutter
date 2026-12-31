import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import '../../ui/notice_modal.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import '../../veil/duplicates.dart';
import '../../veil/roster.dart';
import 'duplicate_compare_screen.dart';

/// Two cards with the same name, asked about one pair at a time above Veil's
/// kinds: the same thing twice (one split by a read, or two books met in a
/// series), or two things? Yes opens both to compare; nothing is drawn when
/// there is nothing to ask. The desk's `BibleDuplicateAsk`.
class DuplicateAsk extends ConsumerStatefulWidget {
  const DuplicateAsk({super.key, required this.projectId});
  final String projectId;

  @override
  ConsumerState<DuplicateAsk> createState() => _DuplicateAskState();
}

class _DuplicateAskState extends ConsumerState<DuplicateAsk> {
  bool _answering = false;

  void _compare(CardPair pair) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuplicateCompareScreen(projectId: widget.projectId, pair: pair),
      ),
    ),
  );

  Future<void> _different(CardPair pair) async {
    setState(() => _answering = true);
    try {
      await keepBothCards(ProviderScope.containerOf(context, listen: false), widget.projectId, pair);
    } catch (e) {
      debugPrint('[veil:duplicates] "different" failed: $e');
      if (!mounted) return;
      unawaited(
        showNoticeModal(
          context,
          eyebrow: 'Veil',
          title: 'That did not save',
          action: 'Got it',
          children: [NoticeText(duplicateError(e))],
        ),
      );
    } finally {
      if (mounted) setState(() => _answering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pairs = ref.watch(duplicateCardsProvider(widget.projectId));
    final pair = pairs.firstOrNull;
    if (pair == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: LitSurface(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Eyebrow(
              pairs.length > 1 ? 'Same card twice? · 1 of ${pairs.length}' : 'Same card twice?',
              color: Ds.accent300,
            ),
            const SizedBox(height: 10),
            Text(titleCase(pair.a.name), style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
            Text(
              'and ${titleCase(pair.b.name)}',
              style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            UiText('Two cards share a name. Are they one and the same?', color: Ds.soft),
            const SizedBox(height: 18),
            GkButton(label: 'Yes, compare them', wide: true, disabled: _answering, onPressed: () => _compare(pair)),
            const SizedBox(height: 10),
            GkButton(
              label: "No, they're different",
              variant: ButtonVariant.outline,
              wide: true,
              busy: _answering,
              onPressed: () => _different(pair),
            ),
          ],
        ),
      ),
    );
  }
}
