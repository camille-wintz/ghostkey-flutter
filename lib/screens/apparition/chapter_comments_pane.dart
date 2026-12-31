import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../core/locate_quote.dart';
import '../../ds/tokens.dart';
import '../../server/dto/wisp.dart';
import '../../ui/button.dart';
import '../../ui/lock_notice.dart';
import '../../ui/text.dart';
import '../../wisp/access.dart';
import 'chapter_comment_card.dart';

/// A chapter critique's margin notes, in the chapter's sheet (the desk's
/// `ChapterComments`). Read-only: a comment is advice to weigh, with no words
/// offered in place of the author's, so there is nothing to apply or rule on.
class ChapterCommentsPane extends ConsumerStatefulWidget {
  const ChapterCommentsPane({
    super.key,
    required this.notes,
    required this.cut,
    required this.text,
    required this.onFind,
    required this.onOpenCritique,
  });
  final List<CritiqueNote> notes;

  /// A preview held some of the critique back.
  final bool cut;

  /// The chapter as it stands.
  final String text;
  final ValueChanged<String> onFind;
  final VoidCallback onOpenCritique;

  @override
  ConsumerState<ChapterCommentsPane> createState() => _ChapterCommentsPaneState();
}

class _ChapterCommentsPaneState extends ConsumerState<ChapterCommentsPane> {
  late Set<String> _here = _placed();

  @override
  void didUpdateWidget(ChapterCommentsPane old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.notes != widget.notes) _here = _placed();
  }

  /// The quotes still in the chapter. Kept, because looking for one can read
  /// the whole chapter.
  Set<String> _placed() => {
    for (final note in widget.notes)
      if (note.quote case final quote? when findQuoteRange(widget.text, quote) != null) quote,
  };

  @override
  Widget build(BuildContext context) {
    final full = ref.watch(capabilityProvider(fullReportsCapability));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final note in widget.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ChapterCommentCard(
                      note: note,
                      onFind: switch (note.quote) {
                        final quote? when _here.contains(quote) => () => widget.onFind(quote),
                        _ => null,
                      },
                    ),
                  ),
                if (widget.notes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Text(
                          'No notes in the margins.',
                          textAlign: TextAlign.center,
                          style: DsStyle.prose(DsText.prose, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 8),
                        UiText(
                          "The critique's report is in Wisp.",
                          step: DsText.ui,
                          color: Ds.mid,
                          align: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                if (widget.cut)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    child: Column(
                      children: [
                        UiText('The full critique has more.', step: DsText.ui, color: Ds.mid, align: TextAlign.center),
                        TextButton(
                          onPressed: () => explainLock(context, full, fullReportsLabel),
                          child: UiText('Read it all', step: DsText.ui, color: Ds.accent300, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: GkButton(
            label: 'Open the critique',
            variant: ButtonVariant.outline,
            wide: true,
            onPressed: widget.onOpenCritique,
          ),
        ),
      ],
    );
  }
}
