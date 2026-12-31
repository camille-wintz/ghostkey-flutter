import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';
import '../../../veil/entity_writes.dart';
import '../../../veil/language/glossary.dart';
import '../../../veil/language/rules_draft.dart';
import '../../phantom/chat_markdown.dart';

/// The rules read off the words: the offer, then what came back, shown as the
/// page will set it, to keep or to put away. Kept, they go after what the
/// author has written. The desk's `LanguageRulesOffer`.
class LanguageRulesOffer extends ConsumerStatefulWidget {
  const LanguageRulesOffer({super.key, required this.target, required this.notes, required this.words});
  final LanguageTarget target;
  final String notes;
  final int words;

  @override
  ConsumerState<LanguageRulesOffer> createState() => _LanguageRulesOfferState();
}

class _LanguageRulesOfferState extends ConsumerState<LanguageRulesOffer> {
  bool _saving = false;
  String? _error;

  Future<void> _keep(String draft) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await editEntity(ref, widget.target.projectId, widget.target.entityId, notes: withRules(widget.notes, draft));
      if (mounted) ref.read(rulesDraftProvider(widget.target).notifier).discard();
    } catch (e) {
      if (mounted) setState(() => _error = languageError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(rulesDraftProvider(widget.target));
    final notifier = ref.read(rulesDraftProvider(widget.target).notifier);
    final draft = rules.draft;
    if (widget.words == 0 && draft == null) return const SizedBox.shrink();
    final error = _error ?? rules.error;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Surface(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              draft == null
                  ? 'Read the rules off your ${widget.words} ${widget.words == 1 ? 'word' : 'words'}'
                  : 'The rules, as the words show them',
              style: DsStyle.prose(DsText.prose, weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (draft == null)
              Text(
                'Its sounds, how its words are built, and how to make more that fit.',
                style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              )
            else
              ChatMarkdown(draft, headings: MarkdownHeadings.large),
            const SizedBox(height: 14),
            if (draft == null)
              GkButton(
                label: 'Deduce the rules',
                variant: ButtonVariant.outline,
                leading: const Icon(LucideIcons.sparkles, size: 16),
                busy: rules.reading,
                onPressed: notifier.deduce,
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GkButton(label: 'Keep in the dossier', busy: _saving, onPressed: () => _keep(draft)),
                  GkButton(
                    label: 'Discard',
                    variant: ButtonVariant.outline,
                    disabled: _saving,
                    onPressed: notifier.discard,
                  ),
                ],
              ),
            if (error != null) ...[
              const SizedBox(height: 12),
              UiText(error, step: DsText.ui, color: Ds.destructive),
            ],
          ],
        ),
      ),
    );
  }
}
