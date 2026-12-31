import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/providers.dart';
import '../../chat/search.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../ui/field.dart';
import '../../ui/text.dart';
import 'chat_list_row.dart';

/// Finding a chat by its name or by the words said in it: the field, and what
/// it found. Nothing typed yet shows [idle], the list as it was.
class ChatSearchList extends ConsumerStatefulWidget {
  const ChatSearchList({
    super.key,
    required this.projectId,
    required this.sessions,
    required this.row,
    required this.idle,
  });

  final String projectId;
  final List<ChatSessionSummary> sessions;
  final Widget Function(FoundChat found) row;
  final Widget idle;

  @override
  ConsumerState<ChatSearchList> createState() => _ChatSearchListState();
}

class _ChatSearchListState extends ConsumerState<ChatSearchList> {
  /// Typed words settle this long before the server is asked about them.
  static const _settle = Duration(milliseconds: 250);

  /// A single letter is in every message.
  static const _minChars = 2;

  final TextEditingController _text = TextEditingController();
  Timer? _timer;
  String _typed = '';
  String _asked = '';

  void _changed(String value) {
    setState(() => _typed = value.trim());
    _timer?.cancel();
    _timer = Timer(_settle, () => setState(() => _asked = _typed));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  Widget _results() {
    final hits = _asked.length < _minChars
        ? const AsyncData(<ChatSearchHit>[])
        : ref.watch(chatSearchProvider((projectId: widget.projectId, query: _asked)));
    // The passages of what was typed before say nothing about what is now.
    final settled = _asked == _typed;
    final found = foundChats(widget.sessions, settled ? hits.value ?? const [] : const [], _typed);
    final note = !settled || hits.isLoading
        ? 'Looking…'
        : hits.hasError
        ? 'The search couldn’t reach the server.'
        : found.isEmpty
        ? 'Nothing by that name, and nothing said like it.'
        : null;
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        for (final chat in found) widget.row(chat),
        if (note != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ChatListRow.margin, vertical: 12),
            child: UiText(note, step: DsText.ui, color: Ds.mid),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(ChatListRow.margin, 8, ChatListRow.margin, 4),
        child: GkField(
          controller: _text,
          placeholder: 'Search chats and what was said',
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _changed,
        ),
      ),
      Expanded(child: _typed.isEmpty ? widget.idle : _results()),
    ],
  );
}
