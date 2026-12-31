import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import 'press.dart';

enum ButtonVariant {
  primary,
  outline,

  /// The hue means what will happen: the one commit that cannot be taken back.
  destructive,
}

/// The one button, and it is the same object in every room: one 16px corner,
/// one blue, no lift. If a surface wants a button that looks different, the
/// answer is a variant here, never a local override.
class GkButton extends StatelessWidget {
  const GkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.disabled = false,
    this.busy = false,
    this.wide = false,
    this.lit = false,
    this.leading,
    this.trailing,
    this.semanticLabel,
  });

  final String label;

  /// Said in place of [label] where the drawn word is cut short.
  final String? semanticLabel;
  final VoidCallback? onPressed;
  final ButtonVariant variant;

  /// "Not available" — dimmed and refusing presses.
  final bool disabled;

  /// "Already going" — a spinner in place of the label.
  final bool busy;

  /// A sheet's commit is a full-width 44px button; the default is the
  /// 34px inline control.
  final bool wide;

  /// Glows: the one press a page is waiting for.
  final bool lit;

  /// A mark ahead of the label — a brand's, say. The button sizes nothing in
  /// it; hand it something already the size it should be. An icon without a
  /// colour of its own takes the label's.
  final Widget? leading;

  /// A mark after the label: the chevron of a button that unfolds a menu.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final inert = disabled || busy;
    final outline = variant == ButtonVariant.outline;
    final destructive = variant == ButtonVariant.destructive;
    final ink = outline
        ? Ds.soft
        : destructive
        ? Ds.destructive
        : Ds.accent;

    return Press(
      onPressed: onPressed,
      enabled: !inert,
      semanticLabel: semanticLabel ?? label,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: wide ? 44 : DsGeom.ctl,
        // A wide one is sized by its page and centres its label: the inset is
        // only what a long label may not run into.
        padding: EdgeInsets.symmetric(horizontal: wide ? 10 : 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DsGeom.radius),
          border: Border.all(
            color: outline
                ? (pressed ? Ds.edgeHi : Ds.edge)
                : destructive
                ? Ds.destructive.withValues(alpha: pressed ? 1 : 0.55)
                : (pressed ? Ds.accent : Ds.accentMix(55)),
          ),
          color: outline
              ? (pressed ? Ds.veil : const Color(0x00000000))
              : destructive
              ? Ds.destructive.withValues(alpha: pressed ? 0.2 : 0.12)
              : Ds.accentMix(pressed ? 20 : 12),
          boxShadow: lit && !disabled
              ? [BoxShadow(color: Ds.accentMix(45), blurRadius: 18, blurStyle: BlurStyle.outer)]
              : null,
        ),
        child: Opacity(
          opacity: disabled ? 0.45 : 1,
          child: Center(
            child: busy
                ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: ink))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (leading != null) ...[
                        IconTheme.merge(
                          data: IconThemeData(color: ink),
                          child: leading!,
                        ),
                        const SizedBox(width: 10),
                      ],
                      Flexible(
                        child: Text(
                          label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DsStyle.ui(
                            DsText.ui,
                            color: ink,
                            weight: FontWeight.w600,
                            tracking: DsTracking.control,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 10),
                        IconTheme.merge(
                          data: IconThemeData(color: ink),
                          child: trailing!,
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
