import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/glossary.dart';
import '../../../server/errors.dart';
import '../../../ui/button.dart';
import '../../../ui/text.dart';
import '../veil_section.dart';
import 'word_row.dart';

/// The language's words, as a sliver, since a dictionary runs to thousands:
/// the desk's table as entries in one column. Editing, an entry opens in a
/// sheet, one goes in by hand, or a list is made from the rules.
class LanguageWordsBand extends StatelessWidget {
  const LanguageWordsBand({
    super.key,
    required this.words,
    required this.error,
    required this.hasRules,
    required this.editing,
    required this.onRetry,
    required this.onAdd,
    required this.onList,
    required this.onOpen,
  });

  final List<GlossaryWord> words;

  /// Why the words could not be read.
  final Object? error;
  final bool hasRules;
  final bool editing;
  final VoidCallback onRetry;
  final VoidCallback onAdd;
  final VoidCallback onList;
  final ValueChanged<GlossaryWord> onOpen;

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      SliverToBoxAdapter(
        child: VeilSection(
          title: 'Its words',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (editing) ...[
                UiText(
                  'Add one at a time, or list what you need and have them made from the rules.',
                  color: Ds.mid,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GkButton(label: 'Add a word', leading: const Icon(LucideIcons.plus, size: 16), onPressed: onAdd),
                    GkButton(
                      label: 'Make a list',
                      variant: ButtonVariant.outline,
                      leading: const Icon(LucideIcons.sparkles, size: 16),
                      disabled: !hasRules,
                      onPressed: onList,
                    ),
                  ],
                ),
                if (!hasRules) ...[
                  const SizedBox(height: 14),
                  UiText(
                    'For a list, write the rules first, or have them read off a few words.',
                    step: DsText.ui,
                    color: Ds.low,
                  ),
                ],
                const SizedBox(height: 20),
              ],
              if (error case final error?) ...[
                UiText(messageFor(error), step: DsText.ui, color: Ds.destructive),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GkButton(label: 'Try again', variant: ButtonVariant.outline, onPressed: onRetry),
                ),
              ] else if (words.isEmpty)
                Text(
                  'No words yet. Add them, or have a list made from the rules.',
                  style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ),
      ),
      SliverList.separated(
        itemCount: words.length,
        separatorBuilder: (context, i) => const SizedBox(height: 6),
        itemBuilder: (context, i) => WordRow(word: words[i], onOpen: editing ? () => onOpen(words[i]) : null),
      ),
    ],
  );
}
