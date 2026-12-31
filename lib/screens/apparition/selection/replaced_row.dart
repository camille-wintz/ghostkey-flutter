import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/press.dart';

/// A pick just landed: the way back, until the author writes on.
class ReplacedRow extends StatelessWidget {
  const ReplacedRow({super.key, required this.onUndo, required this.onDismiss});
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
    child: Row(
      children: [
        Expanded(
          child: Text("It's in the page.", style: DsStyle.ui(DsText.ui, color: Ds.mid)),
        ),
        GkButton(label: 'Undo', variant: ButtonVariant.outline, onPressed: onUndo),
        Press(
          onPressed: onDismiss,
          semanticLabel: 'Dismiss',
          builder: (context, pressed) =>
              SizedBox(width: 44, height: 44, child: Icon(LucideIcons.x, size: 16, color: pressed ? Ds.hi : Ds.low)),
        ),
      ],
    ),
  );
}
