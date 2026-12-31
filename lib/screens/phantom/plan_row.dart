import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/dates.dart';
import '../../ds/tokens.dart';
import '../../server/dto/work_plan.dart';
import 'chat_list_row.dart';

/// One work plan in the list: its name, when it last moved, and how many
/// conversations work under it. Tap starts a new one under it; long-press to
/// open, rename or delete.
class PlanRow extends StatelessWidget {
  const PlanRow({
    super.key,
    required this.plan,
    required this.active,
    required this.onPressed,
    required this.onLongPress,
  });

  final WorkPlanSummary plan;

  /// The open conversation works under this plan.
  final bool active;
  final VoidCallback onPressed;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final count = plan.sessions.length;
    return ChatListRow(
      leading: Container(
        width: ChatListRow.tile,
        height: ChatListRow.tile,
        decoration: BoxDecoration(color: Ds.raiseLit, borderRadius: BorderRadius.circular(DsGeom.radius)),
        child: Icon(LucideIcons.listChecks, size: 20, color: Ds.accent),
      ),
      title: plan.name.isEmpty ? 'Untitled plan' : plan.name,
      semanticLabel: 'New chat under ${plan.name}',
      active: active,
      onPressed: onPressed,
      onLongPress: onLongPress,
      trailing: Text(formatListTime(plan.updatedAt)),
      line: Text(
        count == 0 ? 'No chats yet' : '$count ${count == 1 ? 'chat' : 'chats'}',
        style: DsStyle.ui(ChatListRow.lineStep, color: Ds.low),
      ),
    );
  }
}
