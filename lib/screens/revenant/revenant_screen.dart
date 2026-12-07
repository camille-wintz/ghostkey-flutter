import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/projects.dart';
import '../../server/dto/timelines.dart';
import '../../server/errors.dart';
import '../../server/providers.dart';
import '../../timelines/providers.dart';
import '../../ui/anchored_panel.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../project/project_root.dart';
import '../project/room_entering.dart';
import 'point_sheet.dart';
import 'timeline_row.dart';
import 'timelines_panel.dart';
import 'upright_board.dart';

/// Revenant: the series' timelines, read on the phone one at a time as the
/// desk's board stood upright, the others in the list under the title. Finding, dating and editing stay on the desk for now.
class RevenantScreen extends StatelessWidget {
  const RevenantScreen({super.key});
  static const route = '/revenant';

  @override
  Widget build(BuildContext context) =>
      Entered(room: roomFor(RoomKey.revenant), builder: (context) => const _RevenantRoom());
}

class _RevenantRoom extends ConsumerStatefulWidget {
  const _RevenantRoom();

  @override
  ConsumerState<_RevenantRoom> createState() => _RevenantRoomState();
}

class _RevenantRoomState extends ConsumerState<_RevenantRoom> {
  /// The timeline on the board, by id so it stays put when the list reloads.
  /// Null until picked: the first with anything on it.
  String? _shownId;

  Future<void> _pick(Rect? anchor, {required String title, required List<Timeline> list, required String shown}) async {
    final id = await showAnchoredPanel<String>(
      context,
      anchor: anchor,
      label: 'Timelines',
      builder: (context) => TimelinesPanel(title: title, timelines: list, shown: shown),
    );
    if (id != null && mounted) setState(() => _shownId = id);
  }

  @override
  Widget build(BuildContext context) {
    final projectId = ProjectScope.of(context);
    final room = roomFor(RoomKey.revenant);
    void back() => Navigator.of(context).pop();

    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return StateScreen(message: 'Revenant is part of $plan.', actionLabel: 'Back to project', onAction: back);
    }

    final project = ref.watch(projectProvider(projectId)).value;
    final seriesId = project?.project.seriesId;
    final timelines = seriesId == null ? null : ref.watch(timelinesProvider(seriesId));
    final chapterNumber = project == null
        ? const <String, int>{}
        : {for (final (i, c) in chaptersInTree(project.chapters).indexed) c.id: i + 1};

    final list = timelines?.value;
    final lane = list == null ? -1 : _laneOf(list, _shownId);
    final shown = lane < 0 ? null : list![lane];

    final Widget body;
    if (timelines == null || (timelines.isLoading && !timelines.hasValue)) {
      body = const StateScreen(spinner: true, message: 'Opening the timelines…');
    } else if (timelines.hasError && !timelines.hasValue) {
      body = StateScreen(
        message: 'Could not load the timelines.',
        detail: messageFor(timelines.error),
        actionLabel: 'Try Again',
        onAction: () => ref.invalidate(timelinesProvider(seriesId!)),
        secondaryActionLabel: 'Back to project',
        onSecondaryAction: back,
      );
    } else if (!_hasPoints(timelines.value!)) {
      body = const StateScreen(
        message: 'No timelines yet.',
        detail: 'Find timelines from your book in Revenant on the desktop, and they will show here.',
      );
    } else if (!_drawsAnything(list!, shown!)) {
      body = const StateScreen(
        message: 'Nothing on this timeline yet.',
        detail: 'Pick another from the list under the title.',
      );
    } else {
      body = UprightBoard(
        // A timeline of its own opens fitted to its own story.
        key: ValueKey(shown.id),
        timelines: list,
        lane: lane,
        chapterNumber: chapterNumber,
        onPoint: (point) => showPointSheet(context, point: point, timelines: list, chapterNumber: chapterNumber),
      );
    }

    final bookTitle = project?.project.displayTitle ?? 'Timelines';
    return Scaffold(
      backgroundColor: Ds.void_,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoomTitleBar(
              title: shown == null ? bookTitle : (shown.name.isEmpty ? 'Untitled timeline' : shown.name),
              subtitle: shown == null ? null : RoomSubtitle(eventCount(shown.points.length)),
              titleLabel: 'Timelines',
              onTitle: shown == null || list!.length < 2
                  ? null
                  : (anchor) => _pick(anchor, title: bookTitle, list: list, shown: shown.id),
              onBack: back,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// Where the timeline to show sits in `list`: the one picked, else the first
/// with anything on it; -1 on an empty list.
int _laneOf(List<Timeline> list, String? id) {
  final picked = list.indexWhere((t) => t.id == id);
  if (picked >= 0) return picked;
  final first = list.indexWhere((t) => t.points.isNotEmpty || t.eras.isNotEmpty);
  return first >= 0 ? first : (list.isEmpty ? -1 : 0);
}

/// Whether the board has anything to draw for `shown`: its own points or
/// eras, or a point another timeline shares onto it.
bool _drawsAnything(List<Timeline> list, Timeline shown) =>
    shown.points.isNotEmpty ||
    shown.eras.isNotEmpty ||
    list.any((t) => t.points.any((p) => p.alsoOn.contains(shown.id)));

bool _hasPoints(List<Timeline> timelines) => timelines.any((t) => t.points.isNotEmpty || t.eras.isNotEmpty);
