import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/field.dart';
import '../../../ui/room_back_button.dart';
import '../../../ui/text.dart';
import '../../../veil/language/glossary.dart';
import '../../../veil/language/word_list.dart';
import 'word_suggestion_row.dart';

/// A list of words made from the rules, on its own screen: what the author
/// wants said, one a line, then each word that came back to change, keep or
/// leave out. Going back keeps the list and the words as they are. The desk's
/// `GlossaryTranslateList`.
class WordListScreen extends ConsumerStatefulWidget {
  const WordListScreen({super.key, required this.target, required this.name});
  final LanguageTarget target;
  final String name;

  @override
  ConsumerState<WordListScreen> createState() => _WordListScreenState();
}

class _WordListScreenState extends ConsumerState<WordListScreen> {
  late final _list = TextEditingController(text: ref.read(wordListProvider(widget.target)).list);

  WordList get _notifier => ref.read(wordListProvider(widget.target).notifier);

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  Future<void> _keep() async {
    if (await _notifier.keep() && mounted) Navigator.of(context).pop();
  }

  void _reset() {
    _list.clear();
    _notifier.reset();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(wordListProvider(widget.target));
    // The words are filed from here; keep their list alive to receive them.
    ref.watch(glossaryProvider(widget.target));
    final suggestions = state.suggestions;
    final asked = meaningsIn(state.list).length;
    final kept = state.kept.length;

    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: RoomBackButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  semanticLabel: 'Back to the card',
                ),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BrandTitle('Words you want in ${widget.name}'),
                          const SizedBox(height: 8),
                          Text(
                            'One a line, in your own words. Each is made from the rules, to sound like the rest.',
                            style: DsStyle.prose(
                              const DsStep(17, 25),
                              color: Ds.mid,
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                          if (suggestions == null) ...[
                            const SizedBox(height: 18),
                            GkField(
                              controller: _list,
                              placeholder: 'water\nfriend\nthe old road\nto remember',
                              enabled: !state.busy,
                              minLines: 8,
                              maxLines: 14,
                              onChanged: _notifier.type,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (suggestions != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      sliver: SliverList.separated(
                        itemCount: suggestions.length,
                        separatorBuilder: (context, i) => const SizedBox(height: 6),
                        itemBuilder: (context, i) => WordSuggestionRow(
                          suggestion: suggestions[i],
                          onKeep: (keep) => _notifier.change(i, keep: keep),
                          onWord: (word) => _notifier.change(i, word: word),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  if (state.error case final error?) UiText(error, step: DsText.ui, color: Ds.destructive),
                  if (suggestions == null)
                    GkButton(
                      label: asked == 0 ? 'Translate' : 'Translate $asked ${asked == 1 ? 'word' : 'words'}',
                      wide: true,
                      leading: const Icon(LucideIcons.languages, size: 16),
                      busy: state.busy,
                      disabled: asked == 0,
                      onPressed: _notifier.translate,
                    )
                  else ...[
                    GkButton(
                      label: 'Add $kept ${kept == 1 ? 'word' : 'words'}',
                      wide: true,
                      busy: state.busy,
                      disabled: kept == 0,
                      onPressed: _keep,
                    ),
                    GkButton(
                      label: 'Start again',
                      variant: ButtonVariant.outline,
                      wide: true,
                      disabled: state.busy,
                      onPressed: _reset,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
