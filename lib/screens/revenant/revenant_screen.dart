import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../core/story_time.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/dto/projects.dart';
import '../../server/dto/timelines.dart';
import '../../server/errors.dart';
import '../../server/jobs/job_run.dart';
import '../../server/providers.dart';
import '../../timelines/event_carry.dart';
import '../../timelines/find.dart';
import '../../timelines/point_writes.dart';
import '../../timelines/providers.dart';
import '../../ui/anchored_panel.dart';
import '../../ui/job_running.dart';
import '../../ui/page_notice.dart';
import '../../ui/progress_line.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../wisp/access.dart';
import '../project/project_root.dart';
import '../project/room_entering.dart';
import 'find_button.dart';
import 'find_landing.dart';
import 'found_timelines_sheet.dart';
import 'point_sheet.dart';
import 'story_start_sheet.dart';
import 'timeline_row.dart';
import 'timelines_panel.dart';
import 'upright_board.dart';

/// Revenant: the series' timelines on the phone, one at a time as the desk's
/// board stood upright, the others in the list under the title, with Find
/// timelines at its foot (and as the room's landing before there is one). An
/// event is dated, edited and deleted in the sheet a tap opens, and moved to
/// another date by holding it and dragging; making timelines and events, and eras, stay on the desk.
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

  Future<void> _pick(
    Rect? anchor, {
    required String title,
    required List<Timeline> list,
    required String shown,
    required Widget? Function(VoidCallback close) foot,
  }) async {
    final id = await showAnchoredPanel<String>(
      context,
      anchor: anchor,
      label: 'Timelines',
      builder: (panel) =>
          TimelinesPanel(title: title, timelines: list, shown: shown, foot: foot(() => Navigator.of(panel).pop())),
    );
    if (id != null && mounted) setState(() => _shownId = id);
  }

  void _find(String projectId, {bool force = false}) =>
      ref.read(findTimelinesRunProvider(projectId).notifier).find(force: force);

  /// The found list, then (while nothing in the series is dated) when the
  /// story starts; back from the second goes to the first.
  Future<void> _showFound(String projectId, String seriesId) async {
    while (mounted) {
      final List<TimelineCandidate>? listed;
      final List<Timeline> timelines;
      try {
        listed = await ref.read(foundTimelinesProvider(projectId).future);
        timelines = await ref.read(timelinesProvider(seriesId).future);
      } catch (e) {
        debugPrint('[revenant] the found timelines did not open: $e');
        return;
      }
      if (listed == null || !mounted) return;
      final answer = await showFoundTimelinesSheet(context, candidates: [for (final c in listed) c.against(timelines)]);
      if (answer == null || !mounted) return;
      final pick = answer.pick;
      if (pick == null) return _find(projectId, force: true);
      String? start;
      if (asksStoryStart(timelines)) {
        final said = await showStoryStartSheet(context, name: pick.name);
        if (said == null || !mounted) return;
        if (said.start == null) continue;
        start = said.start!.isEmpty ? null : said.start;
      }
      return ref.read(addTimelineRunProvider(projectId).notifier).add(pick, storyStart: start);
    }
  }

  /// Turn the board to the timeline a lay-out just made: the phone shows one
  /// at a time, and would otherwise stay on the old one.
  Future<void> _showAdded(TimelineCandidate pick, String seriesId) async {
    try {
      final made = pick.madeIn(await ref.read(timelinesProvider(seriesId).future));
      if (made != null && mounted) setState(() => _shownId = made.id);
    } catch (e) {
      debugPrint('[revenant] the added timeline did not open: $e');
    }
  }

  /// An event was carried to another date: move it there, and offer the way
  /// back, since a date is easily dropped a day out.
  Future<void> _move(String seriesId, EventCarry carry) async {
    final messenger = ScaffoldMessenger.of(context);
    final writes = ref.read(pointWritesProvider(seriesId));
    void failed(Object e) {
      debugPrint('[revenant] the event was not moved: $e');
      messenger.showSnackBar(SnackBar(content: Text("The event wasn't moved. ${messageFor(e)}")));
    }

    messenger.hideCurrentSnackBar();
    try {
      final back = await writes.move(carry.point, carry.at, carry.precision);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          persist: false,
          content: Text('Moved to ${formatDate(carry.at, carry.precision)}.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await writes.update(carry.point, back);
              } catch (e) {
                failed(e);
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) failed(e);
    }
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

    // A Find this page watched land opens its list; a lay-out, what it made.
    ref.listen<JobRunState>(findTimelinesRunProvider(projectId), (prev, next) {
      if (prev?.running != true || next.running || next.error != null || seriesId == null) return;
      _showFound(projectId, seriesId);
    });
    ref.listen<JobRunState>(addTimelineRunProvider(projectId), (prev, next) {
      if (prev?.running != true || next.running || next.error != null || seriesId == null) return;
      if (prev!.tag case final TimelineCandidate pick) _showAdded(pick, seriesId);
    });
    final find = ref.watch(findTimelinesRunProvider(projectId));
    final add = ref.watch(addTimelineRunProvider(projectId));
    final found = ref.watch(foundTimelinesProvider(projectId)).value;
    final readable = seriesId != null && manuscriptWords(project!.chapters) != 0 && !tooShortForWholeBook(project);

    final chapterNumber = project == null
        ? const <String, int>{}
        : {for (final (i, c) in chaptersInTree(project.chapters).indexed) c.id: i + 1};

    final list = timelines?.value;
    final lane = list == null ? -1 : _laneOf(list, _shownId);
    final shown = lane < 0 ? null : list![lane];

    // `close` folds whatever the button stands in before the sheet opens.
    Widget findButton([VoidCallback? close]) => FindButton(
      found: found == null ? null : [for (final c in found) c.against(list ?? const [])],
      finding: find.running,
      adding: add.running,
      onFind: () {
        close?.call();
        _find(projectId);
      },
      onShow: () {
        close?.call();
        _showFound(projectId, seriesId!);
      },
    );
    final error = find.error ?? add.error;
    final Widget? status = add.running
        ? ProgressLine(jobProgressLine(add.progress, 'Laying the timeline out'))
        : find.running
        ? ProgressLine(jobProgressLine(find.progress, 'Reading the book'))
        : error != null
        ? Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: PageNotice(error, error: true))
        : null;
    final hasPoints = list != null && _hasPoints(list);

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
    } else if (!hasPoints) {
      body = FindLanding(find: readable ? findButton() : null, status: status);
    } else if (!_drawsAnything(list, shown!)) {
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
        onMove: (carry) => _move(seriesId!, carry),
        onPoint: (point) =>
            showPointSheet(context, seriesId: seriesId!, point: point, timelines: list, chapterNumber: chapterNumber),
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
              subtitle: shown == null
                  ? null
                  : RoomSubtitle(
                      shown.points.isEmpty ? eventCount(0) : '${eventCount(shown.points.length)} · hold to move',
                    ),
              titleLabel: 'Timelines',
              onTitle: shown == null || !hasPoints || (!readable && list.length < 2)
                  ? null
                  : (anchor) => _pick(
                      anchor,
                      title: bookTitle,
                      list: list,
                      shown: shown.id,
                      foot: (close) => readable ? findButton(close) : null,
                    ),
              onBack: back,
            ),
            if (hasPoints) ?status,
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
