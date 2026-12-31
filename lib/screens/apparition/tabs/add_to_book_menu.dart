import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/dock/dock_geometry.dart';
import '../../../ui/press.dart';

/// What the dock's plus can add.
enum BookAddition {
  chapter('New chapter', LucideIcons.bookOpen),
  folder('New folder', LucideIcons.folderPlus),
  note('New note', LucideIcons.stickyNote);

  const BookAddition(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// The plus's menu, risen over the dock, with the page dimmed behind it. It
/// fills the page; a press anywhere off it closes it.
class AddToBookMenu extends StatelessWidget {
  const AddToBookMenu({super.key, required this.onPick, required this.onClose});
  final ValueChanged<BookAddition> onPick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Semantics(
          button: true,
          label: 'Close',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(color: Ds.void_.withValues(alpha: 0.72)),
          ),
        ),
      ),
      Positioned(
        right: dockMargin,
        // The dock's whole height: the page runs under it.
        bottom: MediaQuery.paddingOf(context).bottom + 12,
        width: 212,
        child: TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : DsMotion.screenIn,
          curve: dockEase,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
          ),
          child: Container(
            padding: const EdgeInsets.all(dockPad),
            decoration: BoxDecoration(color: dockGround, borderRadius: BorderRadius.circular(DsGeom.radius)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (final addition in BookAddition.values) _row(addition)],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _row(BookAddition addition) => MergeSemantics(
    child: Press(
      onPressed: () => onPick(addition),
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: pressed ? Ds.veilHi : null,
          borderRadius: BorderRadius.circular(dockInnerRadius),
        ),
        child: Row(
          children: [
            Icon(addition.icon, size: 20, color: Ds.accent),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                addition.label,
                style: DsStyle.ui(const DsStep(16, 24), color: Ds.hi, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
