import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'dock_mark.dart';

/// A page's mark in the dock, softly filled while its page is the current one.
class DockGlyph extends StatelessWidget {
  const DockGlyph({super.key, required this.mark, required this.active, required this.color});
  final DockMark mark;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round">${mark.nodes.replaceAll('%', active ? 'fill="#fff" fill-opacity="0.35"' : '')}</svg>',
    width: 22,
    height: 22,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    excludeFromSemantics: true,
  );
}
