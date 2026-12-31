import 'dart:math';

import 'package:flutter/material.dart';

import '../../chat/work_modes.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../ui/surface.dart';
import '../../ui/text.dart';
import 'phantom_scene.dart';

// The empty thread: what the conversation is for, under the room's picture
// (phantom_scene.dart), then that mode's starter prompts, without it
// (lib/chat/work_modes.dart); the settings change the mode after that. /m/ draws the same screen,
// ghost-key src/mobile/rooms/phantom/ChatIntro.tsx.

class ChatIntro extends StatelessWidget {
  const ChatIntro({
    super.key,
    required this.planning,
    required this.mode,
    required this.onMode,
    required this.onPick,
    this.waitingOnMode = false,
    this.disabled = false,
    this.quiet = false,
  });

  /// No chapters yet — the intro speaks to the plan, not the draft.
  final bool planning;

  /// Null until the author picks what the conversation is for.
  final ChatWorkMode? mode;
  final ValueChanged<ChatWorkMode> onMode;
  final ValueChanged<String> onPick;

  /// A message is held until the pick.
  final bool waitingOnMode;
  final bool disabled;

  /// Nothing to pick or start from: an empty book, whose conversation opens
  /// on the server's question, or a book not known to be otherwise yet.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final mode = this.mode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...switch ((quiet, mode)) {
            (true, _) => const [],
            (false, null) => _doors(context),
            (false, final mode?) => _starters(context, mode),
          },
        ],
      ),
    );
  }

  /// The question and the line under it, midway between what is above and the
  /// rows, which stand on the composer.
  List<Widget> _head(String title, Widget? line) => [
    const Spacer(),
    const SizedBox(height: 16),
    Semantics(
      header: true,
      // One line on a narrow phone too: a second would push the last row off.
      // Centred rather than stretched: a stretched FittedBox grows with the width.
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title, maxLines: 1, softWrap: false, style: DsStyle.prose(const DsStep(30, 38))),
        ),
      ),
    ),
    if (line != null) ...[const SizedBox(height: 8), line],
    const SizedBox(height: 16),
    const Spacer(),
  ];

  List<Widget> _doors(BuildContext context) => [
    // The picture's room (chat_screen.dart draws it behind).
    SizedBox(height: max(0, PhantomScene.heightIn(context) - MediaQuery.paddingOf(context).top - PhantomScene.bar)),
    ..._head(
      'What is this conversation for?',
      waitingOnMode
          ? Text(
              'Pick one and your message goes.',
              textAlign: TextAlign.center,
              style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
            )
          : null,
    ),
    for (final (i, door) in workModeDoors().indexed)
      Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
        child: _ModeDoor(
          door: door,
          lead: door.mode == leadWorkMode,
          enabled: !disabled,
          onPressed: () => onMode(door.mode),
        ),
      ),
    // No composer under the doors to clear the system bar for them.
    SizedBox(height: MediaQuery.paddingOf(context).bottom),
  ];

  List<Widget> _starters(BuildContext context, ChatWorkMode mode) {
    final (title, line) = mode == ChatWorkMode.research
        ? (
            'Ask the world outside your book.',
            'It searches the web, reads the sources, and checks what they say against your chapters.',
          )
        : planning
        ? ('Consult the memory of your plan.', 'It reads your outline and story map, and answers from them.')
        : ('What’s haunting this draft?', 'Ask about a character, a plot hole, or why the middle drags.');
    return [
      ..._head(
        title,
        // Held to 300 by padding: the thread sizes the intro by its intrinsic
        // height, and a ConstrainedBox measures that at the full width.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: max(0, (MediaQuery.sizeOf(context).width - 48 - 300) / 2)),
          child: UiText(line, color: Ds.mid, align: TextAlign.center),
        ),
      ),
      for (final (i, starter) in startersFor(mode, planning: planning).indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
          child: Surface(
            onPressed: disabled ? null : () => onPick(starter.text),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Opacity(
              opacity: disabled ? 0.5 : 1,
              child: Row(
                children: [
                  Icon(starter.icon, size: 20, color: Ds.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: UiText(starter.text, color: Ds.hi, weight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }
}

/// One way into a conversation: the lead lit and larger, the rest quiet.
class _ModeDoor extends StatelessWidget {
  const _ModeDoor({required this.door, required this.lead, required this.enabled, required this.onPressed});
  final WorkModeChoice door;
  final bool lead;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(door.icon, size: lead ? 22 : 18, color: Ds.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (lead)
                Text(door.label, style: DsStyle.prose(const DsStep(19, 24), weight: FontWeight.w600))
              else
                UiText(door.label, color: Ds.hi, weight: FontWeight.w600),
              const SizedBox(height: 2),
              UiText(door.hint, step: DsText.ui, color: Ds.mid),
            ],
          ),
        ),
      ],
    );
    final onTap = enabled ? onPressed : null;
    return lead
        ? LitSurface(onPressed: onTap, semanticLabel: door.label, child: content)
        : Surface(
            onPressed: onTap,
            semanticLabel: door.label,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: content,
          );
  }
}
