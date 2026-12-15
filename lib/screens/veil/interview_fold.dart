import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../../ui/surface.dart';

/// One of two ways to answer a step, folded: its title always, its body only
/// while it is the open one. Opening one closes the other, so the ways never
/// mix. The desk's `BibleInterviewFold`.
class InterviewFold extends StatelessWidget {
  const InterviewFold({super.key, required this.title, required this.open, required this.onOpen, required this.child});

  final String title;
  final bool open;
  final VoidCallback onOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) => Surface(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Press(
          onPressed: open ? null : onOpen,
          semanticLabel: title,
          builder: (context, pressed) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: DsStyle.prose(const DsStep(19, 25), weight: FontWeight.w500, color: open ? Ds.hi : Ds.mid),
                  ),
                ),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: DsMotion.duration,
                  child: Icon(LucideIcons.chevronDown, size: 18, color: open ? Ds.accent300 : Ds.low),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: DsMotion.duration,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: child)
              : const SizedBox(width: double.infinity),
        ),
      ],
    ),
  );
}
