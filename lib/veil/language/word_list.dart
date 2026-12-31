import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../server/bible/glossary.dart';
import '../../server/dto/glossary.dart';
import 'glossary.dart';

/// One word that came back for a list: in unless the author leaves it out.
class WordSuggestion {
  const WordSuggestion({required this.word, required this.meaning, required this.note, this.keep = true});
  final String word;
  final String meaning;
  final String note;
  final bool keep;

  WordSuggestion copyWith({String? word, bool? keep}) =>
      WordSuggestion(word: word ?? this.word, meaning: meaning, note: note, keep: keep ?? this.keep);
}

class WordListState {
  const WordListState({this.list = '', this.suggestions, this.busy = false, this.error});

  /// What the author wants said, one a line, as typed.
  final String list;
  final List<WordSuggestion>? suggestions;
  final bool busy;
  final String? error;

  List<GlossaryWordInput> get kept => [
    for (final s in suggestions ?? const <WordSuggestion>[])
      if (s.keep && s.word.trim().isNotEmpty) GlossaryWordInput(word: s.word.trim(), meaning: s.meaning, note: s.note),
  ];
}

final _bullet = RegExp(r'^[-*•\d.)\s]+');

/// The meanings in a typed list: one a line, less its bullets and numbers,
/// each once.
List<String> meaningsIn(String list) => {
  for (final line in list.split('\n'))
    if (line.replaceFirst(_bullet, '').trim() case final meaning when meaning.isNotEmpty) meaning,
}.toList();

/// A list of words made from the rules: what the author asks for, then what
/// came back to change, keep or leave out. Held for the card's page, so
/// leaving the list's screen does not lose words that were paid for.
class WordList extends Notifier<WordListState> {
  WordList(this.target);
  final LanguageTarget target;

  @override
  WordListState build() => const WordListState();

  void type(String list) => state = WordListState(list: list);

  Future<void> translate() async {
    final meanings = meaningsIn(state.list);
    if (state.busy || meanings.isEmpty) return;
    final list = state.list;
    state = WordListState(list: list, busy: true);
    try {
      final words = await languageRead(ref, () async {
        final out = <GlossaryWordInput>[];
        for (var at = 0; at < meanings.length; at += maxMeaningsPerRead) {
          final part = meanings.sublist(at, min(at + maxMeaningsPerRead, meanings.length));
          out.addAll(await translateMeanings(target.projectId, target.entityId, part));
        }
        return out;
      });
      if (!ref.mounted) return;
      state = WordListState(
        list: list,
        suggestions: words
            ?.map((w) => WordSuggestion(word: w.word, meaning: w.meaning, note: w.note))
            .toList(),
      );
    } catch (e) {
      if (ref.mounted) state = WordListState(list: list, error: languageError(e));
    }
  }

  void change(int index, {String? word, bool? keep}) => state = WordListState(
    list: state.list,
    suggestions: [
      for (final (i, s) in (state.suggestions ?? const <WordSuggestion>[]).indexed)
        i == index ? s.copyWith(word: word, keep: keep) : s,
    ],
  );

  /// File the words still ticked, then start over. A refusal keeps them up.
  Future<bool> keep() async {
    final held = state;
    if (held.busy || held.kept.isEmpty) return false;
    state = WordListState(list: held.list, suggestions: held.suggestions, busy: true);
    try {
      await ref.read(glossaryProvider(target).notifier).add(held.kept);
      if (ref.mounted) state = const WordListState();
      return true;
    } catch (e) {
      if (ref.mounted) {
        state = WordListState(list: held.list, suggestions: held.suggestions, error: languageError(e));
      }
      return false;
    }
  }

  void reset() => state = const WordListState();
}

final wordListProvider = NotifierProvider.autoDispose.family<WordList, WordListState, LanguageTarget>(WordList.new);
