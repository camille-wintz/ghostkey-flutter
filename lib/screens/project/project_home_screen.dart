import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../purchases/plans_link.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/billing.dart';
import '../../server/projects/covers.dart';
import '../../server/providers.dart';
import '../../store/active_project.dart';
import '../../ui/notice_modal.dart';
import 'project_export_sheet.dart';
import 'project_root.dart';
import 'project_settings_sheet.dart';
import 'project_stage.dart';
import 'room_row.dart';

/// The project home — the launcher's project page on a phone. The whole
/// screen is one statement about which book is open: its own cover lights the
/// backdrop, is held above the fold, and names itself before anything else
/// is offered. Then the rooms, as rows — the account's highlighted room first and
/// larger (Apparition by default), and the cover a door to Apparition.
///
/// One way out, not two: the header's "Home" closes the project, and the
/// footer link that said the same thing at the other end of the scroll is
/// gone — a second control for the one action only asks which one is meant.
class ProjectHomeScreen extends ConsumerWidget {
  const ProjectHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = ProjectScope.of(context);
    final data = ref.watch(projectProvider(projectId)).value;
    final access = ref.watch(accessProvider).value;
    final project = data?.project;
    final cover = project != null ? projectCoverUrl(project, data?.assets ?? const []) : null;

    // The wide door is the room the account highlights (`featured_room`,
    // chosen in the desk's Apps menu), so the home leads the same way on every
    // device. Apparition until it loads, when never chosen, and when the pick
    // is a desk room this app does not carry. The book itself always opens
    // Apparition — it is where the book is.
    final featuredKey = ref.watch(preferencesProvider).value?.featuredRoom;
    final featured = rooms.firstWhere(
      (room) => room.key.name == featuredKey,
      orElse: () => roomFor(RoomKey.apparition),
    );
    final apparitionRoom = roomFor(RoomKey.apparition);
    final apparition = capabilityFrom(access, apparitionRoom.capability);

    return ProjectStage(
      project: project,
      coverUrl: cover,
      onHome: () => ref.read(activeProjectProvider.notifier).close(),
      onSettings: project != null ? () => showProjectSettings(context, ref, project) : null,
      onExport: project != null ? () => showProjectExport(context, project) : null,
      onOpenBook: apparition.granted ? () => Navigator.of(context).pushNamed(routeForRoom(apparitionRoom.key)) : null,
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _RoomEntry(room: featured, access: access, primary: true),
          ),
          for (final room in rooms)
            if (room != featured)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RoomEntry(room: room, access: access),
              ),
        ],
      ),
    );
  }
}

class _RoomEntry extends StatelessWidget {
  const _RoomEntry({required this.room, required this.access, this.primary = false});
  final Room room;
  final AccessSnapshot? access;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final state = capabilityFrom(access, room.capability);
    return RoomRow(
      room: room,
      granted: state.granted,
      requiredPlan: state.requiredPlan,
      primary: primary,
      onOpen: () => state.granted
          ? Navigator.of(context).pushNamed(routeForRoom(room.key))
          : _explainLock(context, room, state.requiredPlan),
    );
  }
}

/// What a locked room says when tapped: which plan opens it, and the way
/// to it.
void _explainLock(BuildContext context, Room room, Plan? requiredPlan) {
  final plan = requiredPlan != null ? planName(requiredPlan) : null;
  showNoticeModal(
    context,
    eyebrow: 'Not on your plan',
    title: plan != null ? '${room.title} is part of $plan' : '${room.title} is part of a higher plan',
    action: 'Got it',
    children: [
      NoticeText(
        plan != null
            ? '$plan and the plans above it open ${room.title}. Your plan follows your account rather than this phone, and Account always says which one you are on.'
            : 'A higher plan opens ${room.title}. Your plan follows your account rather than this phone, and Account always says which one you are on.',
      ),
      const PlansLink(),
    ],
  );
}
