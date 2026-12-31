import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/providers.dart';
import '../../ds/tokens.dart';
import '../../server/errors.dart';
import '../../ui/button.dart';
import '../../ui/notice_modal.dart';
import '../../ui/sheet.dart';
import '../../ui/text.dart';
import 'deleted_chat_row.dart';

/// The chat trash (the desk's DeletedChatsModal). Resolves with the id of the
/// chat brought back, for the caller to open, or null when none was.
Future<String?> showDeletedChatsSheet(BuildContext context, {required String projectId}) => showGkSheet<String>(
  context,
  header: Builder(
    builder: (context) => SheetHeader(eyebrow: 'Archive', onClose: () => Navigator.of(context).pop()),
  ),
  builder: (context) => DeletedChatsList(projectId: projectId),
);

class DeletedChatsList extends ConsumerStatefulWidget {
  const DeletedChatsList({super.key, required this.projectId});
  final String projectId;

  @override
  ConsumerState<DeletedChatsList> createState() => _DeletedChatsListState();
}

class _DeletedChatsListState extends ConsumerState<DeletedChatsList> {
  String? _restoring;
  String? _failed;

  Future<void> _restore(String id) async {
    if (_restoring != null) return;
    setState(() {
      _restoring = id;
      _failed = null;
    });
    try {
      await ref.read(conversationProvider(widget.projectId).notifier).restore(id);
      // Closed while it came back: it is in the list, and nothing opens.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(id);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _restoring = null;
        _failed = messageFor(e);
      });
      // One restored or gone from elsewhere leaves the list.
      ref.invalidate(deletedChatsProvider(widget.projectId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final deleted = ref.watch(deletedChatsProvider(widget.projectId));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: NoticeText(
            'Deleted chats wait here. Restoring one brings it back with everything said in it, and opens it.',
          ),
        ),
        if (_failed case final failed?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Semantics(
              liveRegion: true,
              child: UiText('Could not restore the chat. $failed', step: DsText.ui, color: Ds.destructive),
            ),
          ),
        Flexible(
          child: switch (deleted) {
            AsyncValue(value: final chats?) when chats.isEmpty => Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: UiText('No chat has been deleted.', step: DsText.ui, color: Ds.mid),
            ),
            AsyncValue(value: final chats?) => ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: chats.length,
              itemBuilder: (context, i) => DeletedChatRow(
                key: ValueKey(chats[i].id),
                chat: chats[i],
                restoring: _restoring == chats[i].id,
                enabled: _restoring == null,
                onRestore: () => _restore(chats[i].id),
              ),
            ),
            AsyncValue(hasError: true, :final error) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText(
                    'Could not load your deleted chats. ${messageFor(error)}',
                    step: DsText.ui,
                    color: Ds.destructive,
                  ),
                  const SizedBox(height: 12),
                  GkButton(
                    label: 'Try again',
                    variant: ButtonVariant.outline,
                    busy: deleted.isLoading,
                    onPressed: () => ref.invalidate(deletedChatsProvider(widget.projectId)),
                  ),
                ],
              ),
            ),
            _ => Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 24),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent),
                ),
              ),
            ),
          },
        ),
      ],
    );
  }
}
