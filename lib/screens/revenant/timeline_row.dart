import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// One timeline in the room's list: its dot lit in its own colour, its name,
/// and how many events it holds. The one on the board wears its colour.
class TimelineRow extends StatelessWidget {
  const TimelineRow({
    super.key,
    required this.name,
    required this.events,
    required this.colour,
    required this.active,
    required this.onPressed,
  });

  final String name;
  final int events;
  final Color colour;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: '$name, ${eventCount(events)}',
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: active ? colour.withValues(alpha: 0.1) : (pressed ? Ds.veil : const Color(0x00000000)),
        border: Border(left: BorderSide(color: active ? colour : const Color(0x00000000), width: 2.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colour,
              boxShadow: [BoxShadow(color: colour.withValues(alpha: 0.6), blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name.isEmpty ? 'Untitled timeline' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.prose(
                const DsStep(17, 22),
                color: active ? Ds.hi : Ds.soft,
                weight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(eventCount(events), style: DsStyle.ui(DsText.eyebrow, color: active ? colour : Ds.faint)),
        ],
      ),
    ),
  );
}

String eventCount(int n) => n == 1 ? 'One event' : '$n events';
