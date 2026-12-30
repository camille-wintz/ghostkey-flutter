import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../chat/composer.dart';
import '../../chat/questions.dart';
import '../../server/dto/chat_conversation.dart';
import '../../chat/quota_feature.dart';
import '../../chat/refusals.dart';
import '../../ds/tokens.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../ui/state_screen.dart';
import '../../ectoplasm/map_chat.dart';
import '../../ectoplasm/map_places.dart';
import '../../ectoplasm/maps.dart';
import '../account/quota_notice.dart';
import '../media/library_picker_screen.dart';
import '../phantom/attachment_tray.dart';
import '../phantom/chat_composer.dart';
import '../phantom/chat_thread.dart';
import '../phantom/error_bar.dart';
import '../phantom/plan_notice.dart';
import 'map_composer.dart';
import 'map_controls.dart';
import 'map_panel.dart';

/// "Change it": the map's own conversation, under its picture. Nothing is
/// edited by hand — the map changes by being drawn again from what the author
/// asks, as on the desk. It rests as one field and a few quick starts, and
/// opens on what was said while it answers, while it asks something, or when
/// the author looks. A sentence started elsewhere (a tapped place) arrives
/// through [ask] and waits in the field.
///
/// A map not drawn yet has no picture to rest under: it is the conversation
/// alone, on the whole page.
class MapChangePanel extends ConsumerStatefulWidget {
  const MapChangePanel({super.key, required this.mapKey, required this.ask, this.nav, this.example});
  final MapKey mapKey;
  final ValueNotifier<String?> ask;

  /// The views' switch, under a drawn map's panel; null for a map that waits
  /// on its questions.
  final Widget? nav;

  /// A change as it could be asked of this map, in the empty field.
  final String? example;

  @override
  ConsumerState<MapChangePanel> createState() => _MapChangePanelState();
}

class _MapChangePanelState extends ConsumerState<MapChangePanel> {
  MapKey get _key => widget.mapKey;
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();

  /// What the author pressed; null leaves it to what the conversation is doing.
  bool? _opened;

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
    setState(() => _opened = null);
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
    final nav = widget.nav;
    final session = ref.watch(mapChatSessionProvider(_key));
    void retry() => ref.invalidate(mapChatSessionProvider(_key));
    if (session case AsyncError(:final error)) {
      const message = "The map's conversation could not be opened.";
      if (nav == null) {
        return StateScreen(message: message, detail: messageFor(error), actionLabel: 'Try Again', onAction: retry);
      }
      return MapPanel(
        nav: nav,
        children: [
          MapQuiet('$message ${messageFor(error)}'),
          MapChip(label: 'Try again', onPressed: retry),
        ],
      );
    }
    final chat = ref.watch(mapChatProvider(_key));
    final conversation = ref.read(mapChatProvider(_key).notifier);
    ref.listen(mapChatProvider(_key).select((s) => (s.messages.length, s.sessionId)), (_, _) => _scrollToEnd());

    final thread = ChatThread(
      projectId: _key.projectId,
      messages: chat.messages,
      live: chat.live,
      busy: chat.busy,
      loading: chat.loading || !session.hasValue,
      controller: _scroll,
      intro: _Intro(drawn: ref.watch(mapProvider(_key)).value?.drawn ?? false),
      onAnswer: _send,
      onApprove: _approve,
    );
    final error = switch (chat.error) {
      final message? => ErrorBar(message: message, onDismiss: conversation.clearError),
      null => null,
    };

    if (nav == null) {
      return Column(
        children: [
          Expanded(child: thread),
          ?error,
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

    final waits = chat.busy || (chat.messages.isNotEmpty && openQuestionsAt(chat.messages) != null);
    final open = _opened ?? waits;
    return MapPanel(
      nav: nav,
      children: [
        if (open) ...[
          MapPanelHead(
            title: chat.busy ? 'Working on it' : 'What should change?',
            actions: [
              MapIconButton(
                icon: LucideIcons.chevronDown,
                label: 'Fold the conversation',
                onPressed: () => setState(() => _opened = false),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.36, child: thread),
        ] else
          MapSideways(
            children: [
              if (chat.messages.isNotEmpty)
                MapIconButton(
                  icon: LucideIcons.messageSquare,
                  label: 'Show the conversation',
                  onPressed: () => setState(() => _opened = true),
                ),
              MapChip(label: 'Add a place', onPressed: () => _start(MapAsks.add)),
              MapChip(label: 'Rename', onPressed: () => _start(MapAsks.renameAny)),
              MapChip(label: 'Change the look', onPressed: () => _start(MapAsks.look)),
            ],
          ),
        ?error,
        ListenableBuilder(
          listenable: _composer,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AttachmentTray(attachments: _composer.attachments, onRemove: _composer.remove),
              MapComposer(
                controller: _composer.text,
                pasteInterceptor: _composer.pasteInterceptor,
                focusNode: _focus,
                placeholder: widget.example ?? 'Say what should change…',
                onSend: _send,
                onStop: conversation.stop,
                onAttach: _attach,
                answering: chat.answering,
                stopping: chat.stopping,
                canSend: !chat.posting && _composer.canSend && session.hasValue,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the conversation of a map with no picture yet is for.
class _Intro extends StatelessWidget {
  const _Intro({required this.drawn});

  /// Read from the book already, with no picture made of it.
  final bool drawn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
    child: Text(
      drawn
          ? 'This map has no picture yet. Ask for one here and it is drawn.'
          : 'A few questions about your world come first. Answer them here and the map is drawn.',
      textAlign: TextAlign.center,
      style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
    ),
  );
}
