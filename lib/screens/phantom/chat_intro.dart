import 'package:flutter/material.dart';

import '../../chat/work_modes.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';
import 'work_mode_switch.dart';

// The empty thread: what the conversation is for, then that mode's starter
// prompts (lib/chat/work_modes.dart). /m/ draws the same screen,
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
      padding: const EdgeInsets.only(left: 20, right: 20, top: 36, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: switch ((quiet, mode)) {
          (true, _) => [if (mode != null) Eyebrow(workModeChoice(mode).label, color: Ds.accent)],
          (false, null) => _doors(),
          (false, final mode?) => _starters(mode),
        },
      ),
    );
  }

  List<Widget> _doors() => [
    Eyebrow('Phantom Memory', color: Ds.accent),
    const SizedBox(height: 8),
    Text('What is this conversation for?', style: DsStyle.prose(DsText.title, weight: FontWeight.w600)),
    if (waitingOnMode) ...[
      const SizedBox(height: 8),
      Text(
        'Pick one and your message goes.',
        style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
      ),
    ],
    const SizedBox(height: 18),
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
  ];

  List<Widget> _starters(ChatWorkMode mode) {
    final research = mode == ChatWorkMode.research;
    final suggestions = startersFor(mode, planning: planning);
    return [
      Eyebrow(workModeChoice(mode).label, color: Ds.accent),
      const SizedBox(height: 8),
      Text(
        research
            ? 'Ask the world outside your book.'
            : planning
            ? 'Consult the memory of your plan.'
            : 'Consult the memory of your manuscript.',
        style: DsStyle.prose(DsText.title, weight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      UiText(
        research
            ? 'It searches the web, reads the sources, and checks what they say against your chapters.'
            : planning
            ? 'It reads your outline and story map, and answers from them.'
            : 'It reads your chapters as it needs them, and answers from the book itself.',
        color: Ds.mid,
      ),
      const SizedBox(height: 18),
      WorkModeSwitch(value: mode, onChanged: onMode, enabled: !disabled),
      const SizedBox(height: 12),
      for (final (i, text) in suggestions.indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
          child: Press(
            onPressed: () => onPick(text),
            enabled: !disabled,
            builder: (context, pressed) => AnimatedContainer(
              duration: DsMotion.duration,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: pressed ? Ds.accentMix(12) : Ds.panel,
                border: Border.all(color: pressed ? Ds.edgeHi : Ds.edge),
                borderRadius: BorderRadius.circular(DsGeom.radius),
              ),
              child: Opacity(
                opacity: disabled ? 0.5 : 1,
                child: UiText(text, step: DsText.ui, color: Ds.soft),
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
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    enabled: enabled,
    semanticLabel: door.label,
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      padding: lead ? const EdgeInsets.all(16) : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: lead ? Ds.accentMix(pressed ? 20 : 12) : (pressed ? Ds.accentMix(12) : Ds.panel),
        border: lead ? Border.all(color: Ds.accentMix(55)) : null,
        borderRadius: BorderRadius.circular(DsGeom.radius),
        boxShadow: lead ? [BoxShadow(color: Ds.accentMix(30), blurRadius: 18)] : null,
      ),
      child: Row(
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
      ),
    ),
  );
}
