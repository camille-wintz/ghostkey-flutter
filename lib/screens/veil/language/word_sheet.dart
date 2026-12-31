import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../server/bible/glossary.dart';
import '../../../server/dto/glossary.dart';
import '../../../ui/button.dart';
import '../../../ui/field.dart';
import '../../../ui/sheet.dart';
import '../../../ui/text.dart';
import '../../../veil/language/glossary.dart';

/// One word in a sheet: the one pressed, or with no [word] a new one, typed or
/// suggested for its meaning. A new word leaves the sheet up for the next; an
/// edit or a removal closes it once it lands.
Future<void> showWordSheet(
  BuildContext context, {
  required LanguageTarget target,
  required String name,
  GlossaryWord? word,
}) => showGkSheet<void>(
  context,
  builder: (context) => _WordSheet(target: target, name: name, word: word),
);

enum _Busy { suggesting, saving, removing }

class _WordSheet extends ConsumerStatefulWidget {
  const _WordSheet({required this.target, required this.name, required this.word});
  final LanguageTarget target;
  final String name;
  final GlossaryWord? word;

  @override
  ConsumerState<_WordSheet> createState() => _WordSheetState();
}

class _WordSheetState extends ConsumerState<_WordSheet> {
  late final _word = TextEditingController(text: widget.word?.word);
  late final _meaning = TextEditingController(text: widget.word?.meaning);
  late final _note = TextEditingController(text: widget.word?.note);
  _Busy? _busy;
  String? _error;

  /// The last word that went in, said under the fields.
  String? _added;

  @override
  void dispose() {
    _word.dispose();
    _meaning.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(_Busy busy, Future<void> Function() work) async {
    if (_busy != null) return;
    setState(() {
      _busy = busy;
      _error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = languageError(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// A word of the language for the meaning typed; the author can change it
  /// before it goes in.
  Future<void> _suggest() => _run(_Busy.suggesting, () async {
    final words = await ref.read(languageReaderProvider)(
      () => translateMeanings(widget.target.projectId, widget.target.entityId, [_meaning.text.trim()]),
    );
    final first = words?.firstOrNull;
    if (!mounted || first == null) return;
    _word.text = first.word;
    if (_note.text.trim().isEmpty) _note.text = first.note;
  });

  GlossaryWordInput get _typed =>
      GlossaryWordInput(word: _word.text.trim(), meaning: _meaning.text.trim(), note: _note.text.trim());

  Future<void> _save() async {
    final typed = _typed;
    if (typed.word.isEmpty) return;
    await _run(_Busy.saving, () async {
      final glossary = ref.read(glossaryProvider(widget.target).notifier);
      if (widget.word case final word?) {
        await glossary.edit(word, typed);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      await glossary.add([typed]);
      if (!mounted) return;
      _word.clear();
      _meaning.clear();
      _note.clear();
      setState(() => _added = typed.word);
    });
  }

  Future<void> _remove(GlossaryWord word) => _run(_Busy.removing, () async {
    await ref.read(glossaryProvider(widget.target).notifier).remove(word.id);
    if (mounted) Navigator.of(context).pop();
  });

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    final idle = _busy == null;
    // Held so a write that lands while the page behind is rebuilding still has
    // its list.
    ref.watch(glossaryProvider(widget.target));
    return PopScope(
      canPop: idle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            eyebrow: word == null ? 'Add a word' : 'Word',
            onClose: () => Navigator.of(context).maybePop(),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: ListenableBuilder(
                listenable: Listenable.merge([_word, _meaning]),
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    GkField(
                      controller: _word,
                      placeholder: 'The word in ${widget.name}',
                      autofocus: word == null,
                      autocorrect: false,
                      enabled: idle,
                      maxLength: maxGlossaryWord,
                      textInputAction: TextInputAction.next,
                    ),
                    GkField(
                      controller: _meaning,
                      placeholder: 'What it means',
                      enabled: idle,
                      maxLength: maxGlossaryMeaning,
                      textInputAction: TextInputAction.next,
                    ),
                    GkField(
                      controller: _note,
                      placeholder: 'How it is said, where it comes from',
                      enabled: idle,
                      minLines: 2,
                      maxLines: 6,
                      maxLength: maxGlossaryNote,
                    ),
                    if (word == null)
                      Row(
                        spacing: 12,
                        children: [
                          GkButton(
                            label: 'Suggest',
                            variant: ButtonVariant.outline,
                            leading: const Icon(LucideIcons.sparkles, size: 16),
                            busy: _busy == _Busy.suggesting,
                            disabled: !idle || _meaning.text.trim().isEmpty,
                            onPressed: _suggest,
                          ),
                          Expanded(
                            child: UiText('Makes a word for the meaning you typed.', step: DsText.ui, color: Ds.low),
                          ),
                        ],
                      ),
                    if (_error case final error?)
                      UiText(error, step: DsText.ui, color: Ds.destructive)
                    else if (_added case final added?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          '$added is in the dictionary.',
                          style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                    GkButton(
                      label: word == null ? 'Add' : 'Save',
                      wide: true,
                      busy: _busy == _Busy.saving,
                      disabled: !idle || _word.text.trim().isEmpty,
                      onPressed: _save,
                    ),
                    if (word != null)
                      GkButton(
                        label: 'Remove',
                        variant: ButtonVariant.destructive,
                        wide: true,
                        busy: _busy == _Busy.removing,
                        disabled: !idle,
                        onPressed: () => _remove(word),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
