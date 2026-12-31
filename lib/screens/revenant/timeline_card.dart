import 'package:flutter/material.dart';

import '../../server/dto/timelines.dart';
import '../../timelines/timeline_strip.dart';
import '../../ui/strip_card.dart';
import 'strip_painter.dart';
import 'timeline_row.dart';

/// The way into a timeline: its shape on the calendar the whole list shares,
/// over its name, how much it holds and what still has no date.
class TimelineCard extends StatelessWidget {
  const TimelineCard({
    super.key,
    required this.timeline,
    required this.strip,
    required this.colour,
    required this.onOpen,
    required this.onHold,
  });
  final Timeline timeline;
  final TimelineStrip strip;
  final Color colour;
  final VoidCallback onOpen;

  /// Held: rename it or delete it.
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) {
    final name = timeline.name.isEmpty ? 'Untitled timeline' : timeline.name;
    final events = [eventCount(timeline.points.length), ?timelineSpan(timeline)].join(', ');
    final undated = undatedCount(timeline);
    return StripCard(
      strip: StripPainter(strip: strip, hue: colour),
      name: name,
      fact: events,
      open: undated > 0 ? '$undated undated' : null,
      colour: colour,
      ring: StripPainter.ring,
      onOpen: onOpen,
      onHold: onHold,
    );
  }
}
