import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import 'nav_extents.dart';

/// The heading of a panel of rows — a folder of chapters, the series' notes:
/// its mark in the numbers' column, its name in the display face over what it
/// holds. Tap to fold or unfold; hold for its menu, where it has one.
class FolderTile extends StatelessWidget {
  const FolderTile({
    super.key,
    required this.icon,
    required this.name,
    required this.reading,
    required this.open,
    required this.onToggle,
    this.lit = false,
    this.onLongPress,
  });
  final IconData icon;
  final String name;

  /// What it holds.
  final String reading;
  final bool open;

  /// The chapter you're in is inside: the mark lights.
  final bool lit;
  final VoidCallback? onToggle;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: open,
    child: Press(
      onPressed: onToggle ?? () {},
      onLongPress: onLongPress,
      semanticLabel: '$name, $reading',
      builder: (context, pressed) => Container(
        height: folderRowHeight,
        padding: const EdgeInsets.symmetric(horizontal: navRowInset),
        decoration: BoxDecoration(
          color: pressed ? Ds.surf : Ds.panel,
          // Open, its foot is straight: its rows go on below it, or under it
          // while it is pinned.
          borderRadius: BorderRadius.vertical(
            top: const Radius.circular(DsGeom.radius),
            bottom: open ? Radius.zero : const Radius.circular(DsGeom.radius),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: navLeadWidth,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(icon, size: 20, color: lit ? Ds.accent : Ds.low),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.prose(const DsStep(19, 24), color: Ds.hi, weight: FontWeight.w500),
                  ),
                  Text(
                    reading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DsStyle.ui(
                      DsText.ui,
                      color: Ds.low,
                    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedRotation(
              turns: open ? 0.25 : 0,
              duration: DsMotion.duration,
              child: Icon(LucideIcons.chevronRight, size: 18, color: Ds.low),
            ),
          ],
        ),
      ),
    ),
  );
}
