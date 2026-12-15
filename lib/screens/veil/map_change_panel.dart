import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chat/composer.dart';
import '../../server/dto/chat_conversation.dart';
import '../../chat/quota_feature.dart';
import '../../chat/refusals.dart';
import '../../ds/tokens.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/state_screen.dart';
import '../../veil/map_chat.dart';
import '../../veil/map_places.dart';
import '../../veil/maps.dart';
import '../account/quota_notice.dart';
import '../media/library_picker_screen.dart';
import '../phantom/attachment_tray.dart';
import '../phantom/chat_composer.dart';
import '../phantom/chat_thread.dart';
import '../phantom/error_bar.dart';
import '../phantom/plan_notice.dart';
import 'map_ask_chip.dart';

/// "Change it": the map's own conversation beside its picture. Nothing is
/// edited by hand — the map changes by being drawn again from what the
/// author asks, as on the desk. A sentence started elsewhere (a tapped
/// place's sheet) arrives through [ask] and waits in the composer.
class MapChangePanel extends ConsumerStatefulWidget {
  const MapChangePanel({super.key, required this.mapKey, required this.ask, required this.drawn});
  final MapKey mapKey;
  final ValueNotifier<String?> ask;

  /// False while the map waits on its questions: the quick starts are for a
  /// map that has a picture to change.
  final bool drawn;

  @override
  ConsumerState<MapChangePanel> createState() => _MapChangePanelState();
}

class _MapChangePanelState extends ConsumerState<MapChangePanel> {
  MapKey get _key => widget.mapKey;
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();

  late final ComposerController _composer = ComposerController(
    spentIds: () => [
      for (final m in ref.read(mapChatProvider(_key)).messages)
        for (final a in m.attachments) a.id,
    ],
    quotaFor: () => chatQuotaFor(ref.read(quotaProvider).value),
    sendTurn: (text, attachments, model) =>
        ref.read(mapChatProvider(_key).notifier).send(text, attachments, model, manuscript: 'read_only'),
    isBusy: () => ref.read(mapChatProvider(_key)).busy,
  );

  @override
  void initState() {
    super.initState();
    widget.ask.addListener(_take);
    WidgetsBinding.instance.addPostFrameCallback((_) => _take());
  }

  @override
  void dispose() {
    widget.ask.removeListener(_take);
    _composer.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// A started sentence lands in the composer, cursor at its end.
  void _take() {
    final ask = widget.ask.value;
    if (ask == null || !mounted) return;
    widget.ask.value = null;
    _start(ask);
  }

  void _start(String words) {
    _composer.text.value = TextEditingValue(
      text: words,
      selection: TextSelection.collapsed(offset: words.length),
    );
    _focus.requestFocus();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  Future<void> _send([String? override]) async {
    _scrollToEnd();
    final refusal = await _composer.send(override: override);
    if (refusal == null || !mounted) return;
    switch (refusal) {
      case QuotaRefusal(:final feature, :final refused):
        await showQuotaNotice(context, snapshot: ref.read(quotaProvider).value?.lineFor(feature), refused: refused);
      case PlanDenied():
        await showPlanNotice(context, refusal);
    }
  }

  void _approve(ChatMessage answer) {
    _scrollToEnd();
    unawaited(
      ref
          .read(mapChatProvider(_key).notifier)
          .send(answer.approvalLabel ?? '', const [], null, manuscript: 'read_only', approves: answer.id),
    );
  }

  Future<void> _attach() async {
    final picked = await openLibraryPicker(context, projectId: _key.projectId);
    if (picked case [final item, ...]) _composer.attachItem(item);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(mapChatSessionProvider(_key));
    if (session case AsyncError(:final error)) {
      return StateScreen(
        message: "The map's conversation could not be opened.",
        detail: messageFor(error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(mapChatSessionProvider(_key)),
      );
    }
    final chat = ref.watch(mapChatProvider(_key));
    final conversation = ref.read(mapChatProvider(_key).notifier);
    ref.listen(mapChatProvider(_key).select((s) => (s.messages.length, s.sessionId)), (_, _) => _scrollToEnd());

    return Column(
      children: [
        Expanded(
          child: ChatThread(
            projectId: _key.projectId,
            messages: chat.messages,
            live: chat.live,
            busy: chat.busy,
            loading: chat.loading || !session.hasValue,
            controller: _scroll,
            intro: _Intro(drawn: widget.drawn),
            onAnswer: _send,
            onApprove: _approve,
          ),
        ),
        if (chat.error case final error?) ErrorBar(message: error, onDismiss: conversation.clearError),
        if (widget.drawn && !chat.busy)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  MapAskChip(label: 'Add a place', onPressed: () => _start(MapAsks.add)),
                  MapAskChip(label: 'Rename', onPressed: () => _start(MapAsks.renameAny)),
                  MapAskChip(label: 'Change the look', onPressed: () => _start(MapAsks.look)),
                ],
              ),
            ),
          ),
        ListenableBuilder(
          listenable: _composer,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AttachmentTray(attachments: _composer.attachments, onRemove: _composer.remove),
              ChatComposerBar(
                controller: _composer.text,
                pasteInterceptor: _composer.pasteInterceptor,
                focusNode: _focus,
                onSend: _send,
                onStop: conversation.stop,
                onAttach: _attach,
                answering: chat.answering,
                posting: chat.posting,
                stopping: chat.stopping,
                canSend: _composer.canSend && session.hasValue,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the conversation is for, before anything is said in it.
class _Intro extends StatelessWidget {
  const _Intro({required this.drawn});
  final bool drawn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    child: Text(
      drawn
          ? 'Ask for a change and the map is drawn again: move a town, rename a river, another look. Tap a place on the map to start with it.'
          : 'A few questions about your world come first. Answer them here and the map is drawn.',
      textAlign: TextAlign.center,
      style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
    ),
  );
}
