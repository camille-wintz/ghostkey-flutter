import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../server/dto/timelines.dart';
import '../../ui/button.dart';

/// The one button Find timelines is, on the empty room and at the foot of the
/// list: find them, or, once found, back to what was found (Find runs again
/// from there). Dimmed while the server is reading the book or laying a
/// timeline out.
class FindButton extends StatelessWidget {
  const FindButton({
    super.key,
    required this.found,
    required this.finding,
    required this.adding,
    required this.onFind,
    required this.onShow,
    this.foot = false,
    this.readable = true,
  });

  /// The list Find made; null before there is one.
  final List<TimelineCandidate>? found;
  final bool finding;
  final bool adding;
  final VoidCallback onFind;
  final VoidCallback onShow;

  /// At the list's foot, beside New timeline: quieter, and in fewer words.
  final bool foot;

  /// False while the book is too short to read.
  final bool readable;

  @override
  Widget build(BuildContext context) {
    final busy = finding || adding;
    final waiting = found?.where((c) => !c.added).length ?? 0;
    final listed = found != null && !busy;
    return GkButton(
      wide: true,
      variant: foot || (listed && waiting == 0) ? ButtonVariant.outline : ButtonVariant.primary,
      label: adding
          ? (foot ? 'Adding…' : 'Adding a timeline')
          : finding
          ? (foot ? 'Finding…' : 'Finding timelines')
          : !listed
          ? (foot ? 'Find timelines' : 'Find the timelines in your book')
          : waiting > 0
          ? (foot ? '$waiting to add' : '$waiting found to add')
          : (foot ? 'Found' : 'Timelines found'),
      semanticLabel: foot && listed ? (waiting > 0 ? '$waiting found to add' : 'Timelines found') : null,
      leading: listed
          ? const Icon(LucideIcons.listChecks, size: 16)
          : foot
          ? const Icon(LucideIcons.search, size: 16)
          : null,
      disabled: busy || !readable,
      onPressed: listed ? onShow : onFind,
    );
  }
}
