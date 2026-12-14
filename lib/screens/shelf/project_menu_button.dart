import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// The ⋮ that opens a book's menu: a 44px target. [onCover] sets it on a disc
/// of its own, because a cover can be any colour behind it.
class ProjectMenuButton extends StatelessWidget {
  const ProjectMenuButton({super.key, required this.title, required this.onPressed, this.onCover = false});
  final String title;
  final VoidCallback onPressed;
  final bool onCover;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: 'Menu for $title',
    builder: (context, pressed) => SizedBox.square(
      dimension: DsGeom.row,
      child: Center(
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: onCover
                ? Ds.panel.withValues(alpha: pressed ? 1 : 0.85)
                : (pressed ? Ds.veil : const Color(0x00000000)),
          ),
          child: Icon(LucideIcons.ellipsisVertical, size: onCover ? 16 : 18, color: onCover ? Ds.hi : Ds.mid),
        ),
      ),
    ),
  );
}
