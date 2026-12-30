import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';

// The small things pressed in a map's panel.

/// A square press with a mark on it.
class MapIconButton extends StatelessWidget {
  const MapIconButton({super.key, required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Container(
      width: DsGeom.row,
      height: DsGeom.row,
      decoration: BoxDecoration(
        color: pressed ? Ds.raise : Ds.veilHi,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Icon(icon, size: 20, color: onPressed == null ? Ds.faint : Ds.soft),
    ),
  );
}

/// A word to press: a place, a way to travel, a change to start.
class MapChip extends StatelessWidget {
  const MapChip({super.key, required this.label, required this.onPressed, this.selected = false, this.leading});
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Press(
      onPressed: onPressed,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? Ds.accentMix(16) : (pressed ? Ds.raise : Ds.veilHi),
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 7,
          children: [
            ?leading,
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(const DsStep(14, 20), color: selected ? Ds.accent : Ds.soft, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A press that is only its words.
class MapTextButton extends StatelessWidget {
  const MapTextButton({super.key, required this.label, required this.onPressed, this.color, this.padding = 14});
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final double padding;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    builder: (context, pressed) => Opacity(
      opacity: onPressed == null ? 0.45 : (pressed ? 0.7 : 1),
      child: SizedBox(
        height: DsGeom.row,
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Text(
              label,
              style: DsStyle.ui(const DsStep(14, 20), color: color ?? Ds.accent, weight: FontWeight.w600),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One line of presses, scrolled sideways past the panel's edge and fading
/// into it. Fewer than fill the line spread over it when [spread].
class MapSideways extends StatelessWidget {
  const MapSideways({super.key, required this.children, this.gap = 8, this.spread = false});
  final List<Widget> children;
  final double gap;
  final bool spread;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: const LinearGradient(
        stops: [0, 0.9, 1],
        colors: [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
      ).createShader,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: spread ? box.maxWidth - 24 : 0),
          child: Row(
            mainAxisAlignment: spread ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
            spacing: gap,
            children: children,
          ),
        ),
      ),
    ),
  );
}
