import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../inline_edit/selected_text.dart';
import '../../../ui/press.dart';

/// One of the selection's tools in the format bar: an icon and its word. The
/// whole height of the bar takes the press.
class SelectionTool extends StatelessWidget {
  const SelectionTool({super.key, required this.kind, required this.onPressed, this.locked = false});
  final InlineEditKind kind;
  final VoidCallback onPressed;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (kind) {
      InlineEditKind.rephrase => ('Rephrase', LucideIcons.sparkles),
      InlineEditKind.thesaurus => ('Thesaurus', LucideIcons.bookA),
      InlineEditKind.dialogue => ('Format dialogue', LucideIcons.messageSquareQuote),
    };
    return Press(
      onPressed: onPressed,
      builder: (context, pressed) => SizedBox(
        height: 48,
        child: Center(
          widthFactor: 1,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: pressed ? Ds.veil : const Color(0x00000000),
              borderRadius: BorderRadius.circular(DsGeom.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(locked ? LucideIcons.lock : icon, size: 16, color: Ds.accent),
                const SizedBox(width: 6),
                Text(label, style: DsStyle.ui(DsText.ui, color: Ds.hi)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
