import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../access/capability.dart';
import '../../access/plans.dart';
import '../../ds/tokens.dart';
import '../../rooms/rooms.dart';
import '../../server/providers.dart';
import '../../ui/dock/dock_fade.dart';
import '../../ui/dock/room_dock.dart';
import '../../ui/room_subtitle.dart';
import '../../ui/room_title_bar.dart';
import '../../ui/state_screen.dart';
import '../../wisp/pages.dart';
import '../project/project_root.dart';
import 'critique/chapter_critique_tab.dart';
import 'critique/dev_edit_tab.dart';
import 'critique/outline_tab.dart';
import 'critique/reports_tab.dart';

/// The room once it has arrived: its name over the book's in the bar, and
/// four tabs over the dock — the chapter critique first, where Wisp opens, then the
/// reports, the reverse outline and the developmental edit. Each tab keeps
/// its place while another is shown.
class WispRoom extends ConsumerStatefulWidget {
  const WispRoom({super.key});

  @override
  ConsumerState<WispRoom> createState() => _WispRoomState();
}

class _WispRoomState extends ConsumerState<WispRoom> {
  WispTab _tab = WispTab.chapters;

  void _select(WispTab tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final projectId = ProjectScope.of(context);
    final room = roomFor(RoomKey.wisp);
    void back() => Navigator.of(context).pop();

    final gate = ref.watch(capabilityProvider(room.capability));
    if (!gate.granted) {
      final plan = gate.requiredPlan != null ? planName(gate.requiredPlan!) : 'a higher plan';
      return StateScreen(message: 'Wisp is part of $plan.', actionLabel: 'Back to project', onAction: back);
    }

    final bookTitle = ref.watch(projectProvider(projectId)).value?.project.displayTitle;

    return Scaffold(
      backgroundColor: Ds.void_,
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                RoomTitleBar(
                  title: room.title,
                  subtitle: bookTitle == null ? null : RoomSubtitle(bookTitle),
                  onBack: back,
                  line: _tab != WispTab.reports,
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tab.index,
                    children: [
                      ChapterCritiqueTab(onWholeBook: () => _select(WispTab.devEdit)),
                      // Its picture moves only while it is shown.
                      TickerMode(enabled: _tab == WispTab.reports, child: const ReportsTab()),
                      const OutlineTab(),
                      const DevEditTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const DockFade(),
        ],
      ),
      bottomNavigationBar: RoomDock(
        tabs: [for (final t in WispTab.values) (label: t.label, mark: t.mark)],
        current: _tab.index,
        onSelect: (i) => _select(WispTab.values[i]),
      ),
    );
  }
}
