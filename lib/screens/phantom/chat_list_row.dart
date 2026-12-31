import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

/// The shape every row of the chat list has: a drawing, a name with a small
/// fact opposite, and a line under it.
class ChatListRow extends StatelessWidget {
  const ChatListRow({
    super.key,
    required this.leading,
    required this.title,
    required this.semanticLabel,
    required this.onPressed,
    this.onLongPress,
    this.trailing,
    this.line,
    this.inset = 0,
    this.active = false,
  });

  static const DsStep titleStep = DsStep(16, 22);
  static const DsStep lineStep = DsStep(14, 20);

  /// The page's own margin, which the list's headings keep too.
  static const double margin = 24;

  /// The drawing's side.
  static const double tile = 44;

  final Widget leading;
  final String title;
  final String semanticLabel;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final Widget? line;

  /// Set in under the row above by this much.
  final double inset;

  /// The open one.
  final bool active;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    onLongPress: onLongPress,
    semanticLabel: semanticLabel,
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      constraints: const BoxConstraints(minHeight: 50),
      padding: EdgeInsets.fromLTRB(margin + inset, 3, margin, 3),
      color: pressed ? Ds.veil : (active ? Ds.accentMix(10) : const Color(0x00000000)),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DsStyle.ui(titleStep, color: active ? Ds.accent : Ds.hi),
                      ),
                    ),
                    if (trailing case final trailing?) ...[
                      const SizedBox(width: 12),
                      DefaultTextStyle(
                        style: DsStyle.ui(DsText.ui, color: Ds.low),
                        child: trailing,
                      ),
                    ],
                  ],
                ),
                if (line case final line?) ...[const SizedBox(height: 2), line],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
