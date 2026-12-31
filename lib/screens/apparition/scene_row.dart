import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../ui/dot.dart';
import '../../ui/press.dart';

/// One part of a chapter in the scenes sheet, lit while it is the one on the
/// page.
class SceneRow extends StatelessWidget {
  const SceneRow({super.key, required this.label, required this.open, required this.onPressed});
  final String label;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: open,
    child: Press(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => Container(
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: open
              ? Ds.accentMix(12)
              : pressed
              ? Ds.veil
              : const Color(0x00000000),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.ui(DsText.body, color: open ? Ds.hi : Ds.soft),
                ),
              ),
            ),
            if (open) ...[const SizedBox(width: 12), const Dot()],
          ],
        ),
      ),
    ),
  );
}
