import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../timelines/timeline_strip.dart';
import '../../ui/button.dart';
import 'timeline_card.dart';
import 'timelines_head.dart';

/// The series' timelines, top of the stack first, each a card to open, or
/// to hold for its menu; a new one by hand or found in the book at the foot.
class TimelinesList extends StatefulWidget {
  const TimelinesList({
    super.key,
    required this.timelines,
    required this.onOpen,
    required this.onHold,
    required this.onNew,
    required this.find,
  });
  final List<Timeline> timelines;
  final ValueChanged<Timeline> onOpen;
  final ValueChanged<Timeline> onHold;
  final VoidCallback onNew;

  /// Find timelines; null while the book is too short to read.
  final Widget? find;

  @override
  State<TimelinesList> createState() => _TimelinesListState();
}

class _TimelinesListState extends State<TimelinesList> {
  late List<TimelineStrip> _strips = timelineStrips(widget.timelines);

  @override
  void didUpdateWidget(TimelinesList old) {
    super.didUpdateWidget(old);
    if (!identical(old.timelines, widget.timelines)) _strips = timelineStrips(widget.timelines);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          itemCount: widget.timelines.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) return const Padding(padding: EdgeInsets.only(bottom: 16), child: TimelinesHead());
            final timeline = widget.timelines[i - 1];
            return Padding(
              padding: EdgeInsets.only(top: i == 1 ? 0 : 12),
              child: TimelineCard(
                key: ValueKey(timeline.id),
                timeline: timeline,
                strip: _strips[i - 1],
                colour: Ds.track(i - 1),
                onOpen: () => widget.onOpen(timeline),
                onHold: () => widget.onHold(timeline),
              ),
            );
          },
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          spacing: 10,
          children: [
            // Shared by the length of their words, so both fit a 360px phone.
            Expanded(
              flex: 14,
              child: GkButton(
                label: 'New timeline',
                wide: true,
                leading: const Icon(LucideIcons.plus, size: 16),
                onPressed: widget.onNew,
              ),
            ),
            if (widget.find case final find?) Expanded(flex: 15, child: find),
          ],
        ),
      ),
    ],
  );
}
