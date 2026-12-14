import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../server/dto/timelines.dart';
import '../../ui/button.dart';

/// The one button Find timelines is, wherever it stands: find them, or, once
/// found, back to the list (Find runs again from there). Dimmed while the
/// server is reading the book or laying a timeline out.
class FindButton extends StatelessWidget {
  const FindButton({
    super.key,
    required this.found,
    required this.finding,
    required this.adding,
    required this.onFind,
    required this.onShow,
  });

  /// The list Find made; null before there is one.
  final List<TimelineCandidate>? found;
  final bool finding;
  final bool adding;
  final VoidCallback onFind;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final busy = finding || adding;
    final waiting = found?.where((c) => !c.added).length ?? 0;
    final listed = found != null && !busy;
    return GkButton(
      wide: true,
      variant: listed && waiting == 0 ? ButtonVariant.outline : ButtonVariant.primary,
      label: adding
          ? 'Adding a timeline'
          : finding
          ? 'Finding timelines'
          : !listed
          ? 'Find timelines'
          : waiting > 0
          ? '$waiting found to add'
          : 'Timelines found',
      leading: Icon(listed ? LucideIcons.listChecks : LucideIcons.sparkles, size: 16, color: Ds.accent),
      disabled: busy,
      onPressed: listed ? onShow : onFind,
    );
  }
}
