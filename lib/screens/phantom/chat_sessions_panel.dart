import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/drawer_entries.dart';
import '../../chat/models.dart';
import '../../chat/providers.dart';
import '../../chat/quota_feature.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../server/providers.dart';
import '../../ui/panel_head.dart';
import '../../ui/text.dart';
import 'chat_list_row.dart';
import 'chat_search_list.dart';
import 'deleted_chats_door.dart';
import 'deleted_chats_sheet.dart';
import 'new_chat_button.dart';
import 'plan_row.dart';
import 'session_actions.dart';
import 'session_row.dart';

/// The room's chats — its first screen ([page], under the room's own bar), and
/// unfolded from an open chat's title: the work plans with their conversations
/// set in under each (tap a plan for a new chat under it), the saved sessions
/// under no plan by age, newest first (long-press either to rename or delete),
/// the door to the deleted ones, and under them all the press that starts a new
/// one, with the weekly quota line.
///
/// Unfolded, its head is Apparition's — the same [PanelHead] the chapter list
/// wears — and like it, it is a label and not a door: the way out of the room
/// is the chevron in the room's own chrome.
class ChatSessionsPanel extends ConsumerWidget {
  const ChatSessionsPanel({
    super.key,
    required this.projectId,
    required this.onOpened,
    this.page = false,
    this.searching = false,
  });
  final String projectId;

  /// A chat was picked or started: the conversation is on it now.
  final VoidCallback onOpened;

  /// The room's own screen rather than a panel: no head, the bar above
  /// says it.
  final bool page;

  /// The bar's search is open: its field stands over the list.
  final bool searching;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(chatSessionsProvider(projectId));
    final activeId = ref.watch(conversationProvider(projectId).select((s) => s.sessionId));
    final quota = quotaLine(ref.watch(quotaProvider).value?.lineFor(chatQuotaFeature));
    final conversation = ref.read(conversationProvider(projectId).notifier);
    final title = ref.watch(projectProvider(projectId)).value?.project.displayTitle ?? 'Project';
    final count = sessions.value?.sessions.length;

    SessionRow row(ChatSessionSummary session, {bool nested = false, String? passage}) => SessionRow(
      key: ValueKey(session.id),
      session: session,
      nested: nested,
      passage: passage,
      active: session.id == activeId,
      onPressed: () {
        conversation.selectSession(session.id);
        onOpened();
      },
      onLongPress: () => showSessionActions(context, ref, projectId: projectId, session: session),
    );

    final list = _list(context, ref, sessions, row);
    return ColoredBox(
      color: page ? Ds.void_ : Ds.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!page) PanelHead(title: title, meta: count == null ? null : '$count ${count == 1 ? 'chat' : 'chats'}'),
          Expanded(
            child: searching
                ? ChatSearchList(
                    projectId: projectId,
                    sessions: sessions.value?.sessions ?? const [],
                    row: (found) => row(found.session, passage: found.line),
                    idle: list,
                  )
                : list,
          ),
          // Out of the keyboard's way while a search is typed.
          if (!searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(ChatListRow.margin, 0, ChatListRow.margin, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NewChatButton(
                    onPressed: () {
                      conversation.newChat();
                      onOpened();
                    },
                  ),
                  if (quota != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: UiText(quota, step: DsText.eyebrow, color: Ds.low, align: TextAlign.center),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<ChatSessionList> sessions,
    SessionRow Function(ChatSessionSummary session, {bool nested}) row,
  ) {
    // A plans listing that fails leaves the chats as they were: flat.
    final plans = ref.watch(workPlansProvider(projectId)).value ?? const [];
    final activePlanId = ref.watch(conversationProvider(projectId).select((s) => s.workPlanId));
    final deleted = ref.watch(deletedChatsProvider(projectId)).value?.length;
    final conversation = ref.read(conversationProvider(projectId).notifier);

    Widget note(String text) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ChatListRow.margin, vertical: 12),
        child: UiText(text, color: Ds.mid),
      ),
    );

    return CustomScrollView(
      slivers: [
        switch (sessions) {
          AsyncValue(value: (:final sessions, emptyBook: _)?) => switch (drawerEntries(plans, sessions)) {
            final entries when entries.isEmpty => note('No saved chats yet.'),
            final entries => SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, i) => switch (entries[i]) {
                DrawerHeading(:final label) => Padding(
                  padding: const EdgeInsets.fromLTRB(ChatListRow.margin, 12, ChatListRow.margin, 4),
                  child: Semantics(header: true, child: Eyebrow(label)),
                ),
                DrawerPlan(:final plan) => PlanRow(
                  key: ValueKey('plan:${plan.id}'),
                  plan: plan,
                  active: plan.id == activePlanId,
                  onPressed: () {
                    conversation.newChat(plan: (id: plan.id, name: plan.name));
                    onOpened();
                  },
                  onLongPress: () => showPlanActions(context, ref, projectId: projectId, plan: plan),
                ),
                DrawerSession(:final session, :final nested) => row(session, nested: nested),
              },
            ),
          },
          AsyncValue(hasError: true) => note('Could not load your chats.'),
          _ => SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent),
                ),
              ),
            ),
          ),
        },
        SliverPadding(
          padding: const EdgeInsets.only(top: 20, bottom: NewChatButton.ghost + 12),
          sliver: SliverToBoxAdapter(
            child: DeletedChatsDoor(
              count: deleted,
              onPressed: () async {
                final restored = await showDeletedChatsSheet(context, projectId: projectId);
                if (restored == null || !context.mounted) return;
                unawaited(conversation.selectSession(restored));
                onOpened();
              },
            ),
          ),
        ),
      ],
    );
  }
}
