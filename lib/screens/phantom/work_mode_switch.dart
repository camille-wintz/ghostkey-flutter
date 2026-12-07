import 'package:flutter/material.dart';

import '../../chat/work_modes.dart';
import '../../ds/tokens.dart';
import '../../server/dto/chat.dart';
import '../../ui/press.dart';

/// World · Manuscript · Research as one segmented control — the draw size
/// switch's shape, on a surface step rather than a border, the picked
/// segment lit. None lit while the conversation has no mode yet.
class WorkModeSwitch extends StatelessWidget {
  const WorkModeSwitch({super.key, required this.value, required this.onChanged, this.enabled = true});
  final ChatWorkMode? value;
  final ValueChanged<ChatWorkMode> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'What this conversation is for',
    container: true,
    child: Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: Ds.veil, borderRadius: BorderRadius.circular(DsGeom.radius)),
      child: Row(
        children: [
          for (final choice in workModeChoices(value))
            Expanded(
              child: Press(
                onPressed: () => onChanged(choice.mode),
                enabled: enabled,
                semanticLabel: choice.label,
                builder: (context, pressed) {
                  final on = choice.mode == value;
                  return AnimatedContainer(
                    duration: DsMotion.duration,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? Ds.surf : (pressed ? Ds.veil : const Color(0x00000000)),
                      borderRadius: BorderRadius.circular(DsGeom.radius - 3),
                      boxShadow: on ? [BoxShadow(color: Ds.accentMix(30), blurRadius: 14)] : null,
                    ),
                    child: Text(
                      choice.short,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DsStyle.ui(DsText.ui, color: on ? Ds.hi : Ds.mid, weight: FontWeight.w600),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );
}
