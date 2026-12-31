import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/quota_refusals.dart';
import '../../server/bible/glossary.dart';
import '../../server/dto/glossary.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';

typedef LanguageTarget = ({String projectId, String entityId});

/// A language card's words, and the writes on them. Every write lands on the
/// server first and the list becomes what the server now holds; a refusal is
/// thrown to the sheet that asked.
class Glossary extends AsyncNotifier<List<GlossaryWord>> {
  Glossary(this.target);
  final LanguageTarget target;

  @override
  Future<List<GlossaryWord>> build() => getGlossary(target.projectId, target.entityId);

  /// A list past the server's cap goes in parts. One that fails partway can be
  /// sent again whole: the server adds no spelling twice.
  Future<void> add(List<GlossaryWordInput> words) async {
    for (var at = 0; at < words.length; at += maxWordsPerAdd) {
      final part = words.sublist(at, min(at + maxWordsPerAdd, words.length));
      final held = await addGlossaryWords(target.projectId, target.entityId, part);
      if (!ref.mounted) return;
      state = AsyncData(held);
    }
  }

  /// Write what changed on one word; nothing changed is no write.
  Future<void> edit(GlossaryWord from, GlossaryWordInput to) async {
    final word = to.word.trim(), meaning = to.meaning.trim(), note = to.note.trim();
    if (word == from.word && meaning == from.meaning && note == from.note) return;
    final written = await editGlossaryWord(
      target.projectId,
      target.entityId,
      from.id,
      word: word == from.word ? null : word,
      meaning: meaning == from.meaning ? null : meaning,
      note: note == from.note ? null : note,
    );
    if (!ref.mounted) return;
    state = AsyncData([for (final w in state.value ?? const <GlossaryWord>[]) w.id == written.id ? written : w]);
  }

  Future<void> remove(String wordId) async {
    await deleteGlossaryWord(target.projectId, target.entityId, wordId);
    if (!ref.mounted) return;
    state = AsyncData([
      for (final w in state.value ?? const <GlossaryWord>[])
        if (w.id != wordId) w,
    ]);
  }
}

final glossaryProvider = AsyncNotifierProvider.autoDispose.family<Glossary, List<GlossaryWord>, LanguageTarget>(
  Glossary.new,
);

/// One of the language's model reads, with the credits re-read after it. Null
/// when it was refused for want of credits: the app's own notice says so.
Future<T?> languageRead<T>(Ref ref, Future<T> Function() read) async {
  try {
    return await read();
  } catch (e) {
    if (reportQuotaRefusal(e)) return null;
    rethrow;
  } finally {
    if (ref.mounted) ref.invalidate(quotaProvider);
  }
}

/// [languageRead] for a widget, which has no `Ref` of its own.
final languageReaderProvider = Provider<Future<T?> Function<T>(Future<T> Function())>(
  (ref) => <T>(read) => languageRead(ref, read),
);

/// What to tell the author when a word was not written or a read failed.
String languageError(Object e) => switch (e) {
  ServerError(code: 'no_words') => 'Add a few more words first: three at least.',
  ServerError(code: 'glossary_full') => 'This language is full: it holds 5,000 words.',
  ServerError(code: 'upstream_error') => 'Nothing came back. Try again.',
  _ => messageFor(e),
};
