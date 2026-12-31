import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/text.dart';
import '../../../veil/language/glossary.dart';
import '../../phantom/chat_markdown.dart';
import '../veil_section.dart';
import '../veil_section_link.dart';
import 'language_rules_offer.dart';

/// How the language works: the card's dossier text. Reading, it is prose;
/// editing, the ways to change it: on its own screen, by the interview, from
/// the book, or read off the words.
class LanguageRulesBand extends StatelessWidget {
  const LanguageRulesBand({
    super.key,
    required this.target,
    required this.notes,
    required this.words,
    required this.editing,
    required this.filling,
    required this.onEdit,
    required this.onInterview,
    required this.onFill,
  });

  final LanguageTarget target;
  final String notes;

  /// How many words the language holds.
  final int words;
  final bool editing;

  /// A read of the book is under way.
  final bool filling;
  final VoidCallback onEdit;
  final VoidCallback onInterview;

  /// Null when there is no book to read it from.
  final VoidCallback? onFill;

  @override
  Widget build(BuildContext context) {
    final hasRules = notes.trim().isNotEmpty;
    if (!editing) {
      return VeilSection(
        title: 'How it works',
        child: hasRules
            ? ChatMarkdown(notes.trim(), headings: MarkdownHeadings.large)
            : Text(
                'No rules yet. Write them, or have them read off the words.',
                style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
              ),
      );
    }
    return VeilSection(
      title: 'How it works',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiText('How it sounds, how its words are built. New words are made from these.', color: Ds.mid),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Held while the book writes the same text.
              GkButton(
                label: hasRules ? 'Edit the rules' : 'Write the rules',
                leading: const Icon(LucideIcons.penLine, size: 16),
                disabled: filling,
                onPressed: onEdit,
              ),
              GkButton(
                label: 'Answer questions',
                variant: ButtonVariant.outline,
                leading: const Icon(LucideIcons.messagesSquare, size: 16),
                disabled: filling,
                onPressed: onInterview,
              ),
            ],
          ),
          if (onFill case final onFill?) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: VeilSectionLink(
                icon: filling || hasRules ? LucideIcons.refreshCw : LucideIcons.sparkles,
                label: filling
                    ? 'Reading now…'
                    : hasRules
                    ? 'Refresh from the book'
                    : 'Fill from the book',
                onTap: onFill,
              ),
            ),
          ],
          LanguageRulesOffer(target: target, notes: notes, words: words),
        ],
      ),
    );
  }
}
