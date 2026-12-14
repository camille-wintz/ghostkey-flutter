import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../ui/panel_head.dart';
import 'timeline_row.dart';

/// The room's list, unfolded from the title: every timeline in the series,
/// the one on the board marked. Picking one closes the list on it.
class TimelinesPanel extends StatelessWidget {
  const TimelinesPanel({super.key, required this.title, required this.timelines, required this.shown, this.foot});

  /// The book's name, over the list.
  final String title;
  final List<Timeline> timelines;

  /// The id of the timeline on the board.
  final String shown;

  /// Under the list, held in place: what adds to it.
  final Widget? foot;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Ds.panel,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHead(title: title, meta: timelines.length == 1 ? '1 timeline' : '${timelines.length} timelines'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              for (final (index, timeline) in timelines.indexed)
                TimelineRow(
                  key: ValueKey(timeline.id),
                  name: timeline.name,
                  events: timeline.points.length,
                  colour: Ds.track(index),
                  active: timeline.id == shown,
                  onPressed: () => Navigator.of(context).pop(timeline.id),
                ),
            ],
          ),
        ),
        if (foot != null) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: foot),
      ],
    ),
  );
}
