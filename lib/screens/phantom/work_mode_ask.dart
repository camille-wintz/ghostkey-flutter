import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import 'work_mode_switch.dart';

/// In the composer's place on a conversation made before modes: what it is
/// for, asked before its next message goes. [waiting]: a message is held for
/// the pick. Clears the system bar the way the composer does.
class WorkModeAsk extends StatelessWidget {
  const WorkModeAsk({super.key, required this.onPick, required this.waiting, this.enabled = true});
  final ValueChanged<ChatWorkMode> onPick;
  final bool waiting;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ds.panel,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              waiting ? 'Pick what this conversation is for, and your message goes:' : 'What is this conversation for?',
              style: DsStyle.prose(DsText.body, color: Ds.mid).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            WorkModeSwitch(value: null, onChanged: onPick, enabled: enabled),
          ],
        ),
      ),
    ),
  );
}
