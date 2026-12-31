import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../autosave/draft_journal.dart';
import '../../../core/words.dart';
import '../../../recovery/open_chapter.dart';
import '../../../recovery/providers.dart';
import '../../../recovery/words.dart';
import '../../../server/dto/projects.dart';
import '../../../server/dto/versions.dart';
import '../room_alert.dart';
import 'old_text.dart';
import 'recovery_card.dart';
import 'recovery_list.dart';
import 'recovery_page.dart';
import 'restore_footer.dart';

/// One text the document has been. [aside] when it is on this phone and was
/// never the server's.
typedef _Earlier = ({String at, String content, int words, WordsSetAside? aside});

/// Every door to [ChapterVersionsScreen]. Shut while words are still coming in.
Future<void> openChapterVersions(
  BuildContext context, {
  required String projectId,
  required String documentId,
  required DocumentKind kind,
  required String title,
  required OpenChapter open,
}) => open.capturing
    ? showRoomAlert(
        context,
        title: 'Still taking words down',
        message: 'Finish the recording first, so nothing you said lands in an older version.',
      )
    : Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ChapterVersionsScreen(projectId: projectId, documentId: documentId, kind: kind, title: title, open: open),
        ),
      );

/// The open document's earlier versions, over the editor holding it: what was
/// set aside on this phone, then what the server kept. One opens to be read;
/// restoring it goes through [open], and lands back on the page.
class ChapterVersionsScreen extends ConsumerWidget {
  const ChapterVersionsScreen({
    super.key,
    required this.projectId,
    required this.documentId,
    required this.title,
    required this.open,
    this.kind = DocumentKind.chapter,
  });

  final String projectId;
  final String documentId;
  final String title;
  final OpenChapter open;

  /// The server keeps versions of chapters only.
  final DocumentKind kind;

  static _Earlier _onServer(ChapterVersion v) => (at: v.createdAt, content: v.content, words: v.wordCount, aside: null);

  static _Earlier _onPhone(WordsSetAside words) => (
    at: DateTime.fromMillisecondsSinceEpoch(words.draft.savedAt).toUtc().toIso8601String(),
    content: words.draft.content,
    words: countWords(words.draft.content),
    aside: words,
  );

  /// Words set aside are let go only once the server has them.
  Future<void> _restore(DraftJournal journal, _Earlier version) async {
    await open.restore(version.content);
    final aside = version.aside;
    if (aside == null) return;
    try {
      await open.settle();
    } catch (_) {
      return; // On the page, and the autosave retries it. The copy stays.
    }
    await journal.dropAside(aside);
  }

  Future<void> _read(BuildContext context, WidgetRef ref, _Earlier version) async {
    final journal = ref.read(draftJournalProvider);
    // The version the page already is has nothing to restore.
    final same = version.content == open.text;
    final restored = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RecoveryPage(
          title: savedMoment(version.at),
          subtitle: wordsLabel(version.words),
          body: OldText(version.content),
          footer: same
              ? null
              : RestoreFooter(
                  note: 'The page as it is now is kept as a version, so you can come back to it.',
                  onRestore: () => _restore(journal, version),
                ),
        ),
      ),
    );
    if (restored == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (projectId: projectId, documentId: documentId);
    final provider = chapterVersionsProvider(key);
    final onPhone = [...?ref.watch(wordsSetAsideProvider(key)).value?.map(_onPhone)];
    final onServer = kind == DocumentKind.note
        ? const AsyncData(<_Earlier>[])
        : ref.watch(provider).whenData((versions) => [...versions.map(_onServer)]);
    final now = countWords(open.text);
    return RecoveryPage(
      title: 'Earlier versions',
      subtitle: title,
      body: RecoveryList<_Earlier>(
        // What is on this phone is shown whatever the server answers.
        read: onPhone.isEmpty ? onServer : AsyncData([...onPhone, ...?onServer.value]),
        failed: 'The versions would not open',
        empty: 'No earlier versions yet.',
        emptyDetail: 'One is kept each time the chapter has changed by a hundred words or so.',
        lead: onPhone.isNotEmpty && onServer.hasError
            ? 'Only what is on this phone. The other versions would not open just now.'
            : 'This ${kind.name} as it was, newest first.',
        onRetry: () => ref.invalidate(provider),
        itemBuilder: (context, version) => RecoveryCard(
          title: savedMoment(version.at),
          detail: [
            if (version.aside != null) 'Only on this phone',
            wordsLabel(version.words),
            version.content == open.text ? 'the page as it is now' : againstNow(version.words, now),
          ].join(' · '),
          opening: openingWords(version.content),
          onPressed: () => _read(context, ref, version),
        ),
      ),
    );
  }
}
