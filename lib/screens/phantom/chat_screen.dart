import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../chat/arrival.dart';
import '../../chat/composer.dart';
import '../../chat/models.dart';
import '../../server/dto/chat_conversation.dart';
import '../../chat/providers.dart';
import '../../chat/quota_feature.dart';
import '../../chat/refusals.dart';
import '../../chat/work_modes.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/analytics/gate.dart';
import '../../server/dto/chat.dart';
import '../../server/dto/projects.dart';
import '../../server/errors.dart';
import '../../server/media/api.dart';
import '../../server/providers.dart';
import '../../ui/anchored_panel.dart';
import '../../ui/room_bar_action.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../account/quota_notice.dart';
import '../media/library_picker_screen.dart';
import 'attach_menu_sheet.dart';
import 'attachment_tray.dart';
import 'chapter_picker_sheet.dart';
import 'chat_composer.dart';
import 'chat_intro.dart';
import 'chat_sessions_panel.dart';
import 'chat_settings_sheet.dart';
import 'chat_thread.dart';
import 'error_bar.dart';
import 'long_thread_note.dart';
import 'phantom_scene.dart';
import 'plan_notice.dart';
import 'review/review_button.dart';
import 'review/review_screen.dart';
import 'work_mode_ask.dart';

/// The room: its list of chats, which it opens on, and the one opened from it.
/// With no chat to list it opens on a new one, and back leaves the room.
/// One widget holds both, so what the author typed, attached and picked
/// survives a look at the list.
///
/// A chat is top bar (back · the chat's name · settings) · the thread · the
/// pending turn · composer. Its name unfolds the same list, for going from
/// chat to chat.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.projectId, this.arrival});
  final String projectId;

  /// Open on this conversation, and say its first message.
  final ChatArrival? arrival;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  String get _projectId => widget.projectId;

  /// Showing the list rather than a chat. A door elsewhere opens on its
  /// conversation, and its way back is out to that door.
  late bool _listing = widget.arrival == null;

  /// The list's search is open.
  bool _searching = false;

  /// The lists were kept from an earlier visit and are not being read again yet.
  late bool _stale;

  /// What the author picked — session-wide, not persisted, applied per send.
  /// Null until they pick: the turn then names no model and the server's
  /// default answers.
  String? _model;

  /// Whether the assistant may edit chapters — sent with every message as the
  /// conversation's "Write in the manuscript" / "Read only" switch. Write by
  /// default: a fix asked for in the chat lands in the chapter.
  bool _manuscriptWrites = true;

  /// A file that could not be attached, said once above the composer.
  String? _attachError;

  /// A message held until the author picks what the conversation is for:
  /// the words a starter or an arrival sent (null: the composer's own).
  ({String? override})? _held;

  /// How the open conversation stands on what it is for.
  WorkModeState _modeState() {
    final chat = ref.read(conversationProvider(_projectId));
    return workModeState(
      kept: chat.workMode,
      picked: chat.pickedMode,
      emptyBook: ref.read(chatSessionsProvider(_projectId)).value?.emptyBook,
      loading: chat.loading,
      beside: chat.view?.kind,
    );
  }

  late final ComposerController _composer = ComposerController(
    spentIds: () => [
      for (final m in ref.read(conversationProvider(_projectId)).messages)
        for (final a in m.attachments) a.id,
    ],
    quotaFor: () => chatQuotaFor(ref.read(quotaProvider).value),
    sendTurn: (text, attachments, model) => ref
        .read(conversationProvider(_projectId).notifier)
        .send(text, attachments, model, manuscript: _manuscriptWrites ? 'write' : 'read_only'),
    isBusy: () => ref.read(conversationProvider(_projectId)).busy,
  );
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.arrival case final arrival?) WidgetsBinding.instance.addPostFrameCallback((_) => _arrive(arrival));
    // Events only reach the list while the room is open, so one kept from an
    // earlier visit is read again on the way in.
    _stale = ref.exists(chatSessionsProvider(_projectId));
    if (_stale) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _stale = false;
        ref.invalidate(chatSessionsProvider(_projectId));
      });
    }
  }

  Future<void> _arrive(ChatArrival arrival) async {
    await ref.read(conversationProvider(_projectId).notifier).selectSession(arrival.sessionId);
    if (!mounted) return;
    if (arrival.attach case (:final itemId, :final title)) _composer.attachItemRef(itemId: itemId, title: title);
    if (arrival.draft case final draft?) _composer.text.text = draft;
    if (arrival.ask case final ask?) await _send(ask);
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The thread is reversed, so its bottom is offset 0.
  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  /// The press on an answer's button: its label as the message, and the answer
  /// it approves. A refusal has nothing to explain here that the send's own error
  /// bar doesn't.
  void _approve(ChatMessage answer) {
    _scrollToEnd();
    unawaited(
      ref
          .read(conversationProvider(_projectId).notifier)
          .send(
            answer.approvalLabel ?? '',
            const [],
            _model,
            manuscript: _manuscriptWrites ? 'write' : 'read_only',
            approves: answer.id,
          ),
    );
  }

  Future<void> _send([String? override]) async {
    // A conversation with no mode holds the message until the author picks.
    if (_modeState().needed) {
      setState(() => _held = (override: override));
      return;
    }
    _scrollToEnd();
    final refusal = await _composer.send(override: override, model: _model);
    if (refusal == null || !mounted) return;
    // A wall the server counted where it refused says so; every other one —
    // the cached snapshot stopping the send before any request — is reported
    // here, as the notice opens. The chat's own line and the chat's room are
    // the vocabulary the desk reports in too.
    if (!refusal.counted) {
      switch (refusal) {
        case QuotaRefusal():
          reportGateShown(GateKind.quota, chatQuotaFeature);
        case PlanDenied(:final capability):
          reportGateShown(GateKind.plan, capability ?? 'phantom.chat');
      }
    }
    switch (refusal) {
      case QuotaRefusal(:final feature, :final refused):
        await showQuotaNotice(context, snapshot: ref.read(quotaProvider).value?.lineFor(feature), refused: refused);
      case PlanDenied():
        await showPlanNotice(context, refusal);
    }
  }

  /// The author's pick of what the conversation is for; a held message goes
  /// with it.
  void _pickMode(ChatWorkMode mode) {
    final held = _held;
    unawaited(ref.read(conversationProvider(_projectId).notifier).setMode(mode));
    if (held == null) return;
    setState(() => _held = null);
    unawaited(_send(held.override));
  }

  /// Whether the list is known to have nothing in it: read, and no newer read
  /// on its way. Not said of an empty book, whose new chat has no question to
  /// open on.
  bool _nothingSaved() {
    final sessions = ref.watch(chatSessionsProvider(_projectId));
    if (_stale || sessions.isLoading || sessions.hasError) return false;
    final list = sessions.value;
    return list != null && !list.emptyBook && list.sessions.isEmpty;
  }

  void _openThread() => setState(() {
    _listing = false;
    _searching = false;
  });

  /// Back to the list, leaving the chat: it goes on answering on the server,
  /// and its row says so. A message held for a mode belonged to that chat.
  void _toList() {
    ref.read(conversationProvider(_projectId).notifier).newChat();
    setState(() {
      _listing = true;
      _held = null;
    });
  }

  void _openChats(Rect? anchor) {
    showAnchoredPanel<void>(
      context,
      anchor: anchor,
      label: 'Chats',
      builder: (context) => ChatSessionsPanel(projectId: _projectId, onOpened: () => Navigator.of(context).pop()),
    );
  }

  void _openSettings(ChatWorkMode? mode) => showChatSettingsSheet(
    context,
    projectId: _projectId,
    model: _model,
    manuscriptWrites: _manuscriptWrites,
    onModel: (model) => setState(() => _model = model),
    onManuscriptWrites: (writes) => setState(() => _manuscriptWrites = writes),
    mode: mode,
    onMode: _pickMode,
  );

  void _openReview(ChatView view) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReviewScreen(projectId: _projectId, view: view),
    ),
  );

  Future<void> _attach() async {
    final choice = await showAttachMenuSheet(context);
    if (choice == null || !mounted) return;
    switch (choice) {
      case AttachChoice.chapter:
        final doc = await showChapterPickerSheet(
          context,
          projectId: _projectId,
          attachedDocumentIds: _composer.attachedDocumentIds,
        );
        if (doc != null) _composer.attachChapter(doc);
      case AttachChoice.file:
        await _attachFile();
      case AttachChoice.picture:
        final picked = await openLibraryPicker(context, projectId: _projectId);
        if (picked case [final item, ...]) _composer.attachItem(item);
    }
  }

  /// Pick a file and upload it into the library on the chat's behalf — the
  /// one place a file becomes words — then attach the item it made.
  Future<void> _attachFile() async {
    final PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        dialogTitle: 'Attach a file',
        type: FileType.custom,
        // json: a Claude or ChatGPT chat export, which the library reads.
        allowedExtensions: const ['docx', 'pdf', 'txt', 'md', 'json'],
      );
    } catch (e) {
      setState(() => _attachError = 'The file picker would not open. $e');
      return;
    }
    if (file == null) return;
    final name = file.name;
    try {
      final bytes = await file.readAsBytes();
      await _composer.attachFile(() => uploadMedia(_projectId, bytes, filename: name, origin: 'chat'));
      if (mounted) setState(() => _attachError = null);
    } catch (e) {
      final code = e is ServerError ? e.code : '';
      if (mounted) {
        setState(
          () => _attachError = switch (code) {
            'unreadable' => 'That file has no text in it — a scanned PDF needs the handwriting scan.',
            'content_too_large' => 'That file is too large to attach.',
            'unsupported_type' => 'Only .docx, .pdf, text and chat-export .json files can be attached.',
            _ => 'The file could not be attached. ${messageFor(e)}',
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(conversationProvider(_projectId));
    // Watched here too so the catalog is fetching before the settings open.
    final modelLabel = chatModelLabel(ref.watch(chatModelsProvider), _model);
    final conversation = ref.read(conversationProvider(_projectId).notifier);
    final project = ref.watch(projectProvider(_projectId)).value;
    final chapters = project?.chapters;
    final planning = chapters != null && chaptersInTree(chapters).isEmpty;
    final list = ref.watch(chatSessionsProvider(_projectId)).value;
    final activeId = chat.sessionId;
    // Nothing said yet: the room's name, over the book's.
    final opening = !chat.loading && threadIsEmpty(chat.messages, chat.live);
    final title = activeId == null
        ? (opening ? roomFor(RoomKey.phantom).title : 'New conversation')
        : (list?.sessions.where((s) => s.id == activeId).firstOrNull?.title ?? 'Chat');
    final mode = workModeState(
      kept: chat.workMode,
      picked: chat.pickedMode,
      emptyBook: list?.emptyBook,
      loading: chat.loading,
      beside: chat.view?.kind,
    );
    final shownMode = mode.mode;
    // The picture belongs to the question of what the conversation is for.
    final asking = opening && mode.needed;

    // A message landing or a conversation opening is the one time the
    // thread must show its end regardless of where the author had scrolled.
    ref.listen(
      conversationProvider(_projectId).select((s) => (s.messages.length, s.sessionId)),
      (_, _) => _scrollToEnd(),
    );

    final nothingSaved = _nothingSaved();
    if (_listing && nothingSaved) {
      // Kept, not derived: the first message makes a chat to list, and must
      // not bring the list up over it.
      _listing = false;
      _searching = false;
    }
    final backLeaves = widget.arrival != null || nothingSaved;

    if (_listing) {
      // Back closes the search before it leaves the room.
      return PopScope(
        canPop: !_searching,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _searching = false);
        },
        child: SafeArea(
          child: Column(
            children: [
              RoomTitleBar(
                title: roomFor(RoomKey.phantom).title,
                subtitle: project == null ? null : RoomSubtitle(project.project.title),
                onBack: () => Navigator.of(context).maybePop(),
                line: false,
                trailing: RoomBarAction(
                  icon: _searching ? LucideIcons.x : LucideIcons.search,
                  onPressed: () => setState(() => _searching = !_searching),
                  semanticLabel: _searching ? 'Close search' : 'Search conversations',
                ),
              ),
              Expanded(
                child: ChatSessionsPanel(
                  projectId: _projectId,
                  page: true,
                  searching: _searching,
                  onOpened: _openThread,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final thread = ColoredBox(
      color: Ds.void_,
      child: Stack(
        children: [
          if (asking) Positioned(top: 0, left: 0, right: 0, child: PhantomScene(scroll: _scroll)),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                RoomTitleBar(
                  title: title,
                  titleLabel: '$title, open your chats',
                  onBack: () => Navigator.of(context).maybePop(),
                  backLabel: backLeaves ? 'Back' : 'Back to your chats',
                  onTitle: _openChats,
                  overArt: asking,
                  subtitle: switch ((opening, shownMode)) {
                    (true, _) => project == null ? null : RoomSubtitle(project.project.title),
                    (false, final mode?) => RoomSubtitle(workModeChoice(mode).label),
                    (false, null) => null,
                  },
                  trailing: RoomBarAction(
                    icon: LucideIcons.settings,
                    onPressed: () => _openSettings(mode.locked ? null : shownMode),
                    semanticLabel:
                        'Chat settings: ${[if (shownMode != null) workModeChoice(shownMode).label, ?modelLabel, _manuscriptWrites ? 'writing in the manuscript' : 'read only'].join(', ')}',
                  ),
                ),
                Expanded(
                  child: ChatThread(
                    projectId: _projectId,
                    onApprove: _approve,
                    messages: chat.messages,
                    live: chat.live,
                    busy: chat.busy,
                    loading: chat.loading,
                    controller: _scroll,
                    intro: ChatIntro(
                      planning: planning,
                      mode: shownMode,
                      onMode: _pickMode,
                      onPick: _send,
                      waitingOnMode: _held != null,
                      disabled: chat.busy,
                      quiet: mode.locked || mode.unsure,
                    ),
                    onAnswer: _send,
                  ),
                ),
                if (chat.error case final error?) ErrorBar(message: error, onDismiss: conversation.clearError),
                if (_attachError case final error?)
                  ErrorBar(message: error, onDismiss: () => setState(() => _attachError = null)),
                if (chat.messages.length > longThread) const LongThreadNote(),
                ListenableBuilder(
                  listenable: _composer,
                  builder: (context, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (chat.view case final view? when canReview(view))
                        ReviewButton(view: view, onPressed: () => _openReview(view)),
                      if (mode.needed && chat.messages.isNotEmpty)
                        WorkModeAsk(onPick: _pickMode, waiting: _held != null, enabled: !chat.busy),
                      // Nothing goes until the author says what the conversation
                      // is for: the intro's doors, or the ask above.
                      if (!mode.needed) ...[
                        AttachmentTray(attachments: _composer.attachments, onRemove: _composer.remove),
                        ChatComposerBar(
                          controller: _composer.text,
                          pasteInterceptor: _composer.pasteInterceptor,
                          onSend: _send,
                          onStop: conversation.stop,
                          onAttach: _attach,
                          answering: chat.answering,
                          posting: chat.posting,
                          stopping: chat.stopping,
                          canSend: _composer.canSend,
                          onPage: opening,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // The phone's own back leaves a chat for the list first, when there is one.
    return PopScope(
      canPop: backLeaves,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _toList();
      },
      child: thread,
    );
  }
}
