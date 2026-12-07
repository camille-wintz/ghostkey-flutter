import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../ui/state_screen.dart';
import '../project/project_root.dart';
import '../project/room_entering.dart';
import 'corkboard_home.dart';

/// Ouija Board: the series' corkboards — moodboards and mind maps — and the
/// research that draws them.
class CorkboardScreen extends StatelessWidget {
  const CorkboardScreen({super.key});
  static const route = '/corkboard';

  @override
  Widget build(BuildContext context) =>
      Entered(room: roomFor(RoomKey.corkboard), builder: (context) => const _CorkboardRoom());
}

class _CorkboardRoom extends ConsumerWidget {
  const _CorkboardRoom();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = roomFor(RoomKey.corkboard);
    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return Scaffold(
        backgroundColor: Ds.void_,
        body: StateScreen(
          message: 'Ouija Board is part of $plan.',
          actionLabel: 'Back to project',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }
    return CorkboardHome(projectId: ProjectScope.of(context));
  }
}
