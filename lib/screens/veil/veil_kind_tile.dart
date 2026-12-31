import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/press.dart';
import 'veil_kind_face.dart';

/// One kind of card as a door on Veil's front page: its picture, its name and
/// a line on what is behind it. [wide] lays the picture beside the words.
class VeilKindTile extends StatelessWidget {
  const VeilKindTile({super.key, required this.type, required this.onTap, this.wide = false});
  final BibleEntityType type;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final face = VeilKindFace.of(type);
    final picture = SvgPicture.asset(face.art, fit: BoxFit.cover, excludeFromSemantics: true);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(face.name, style: DsStyle.prose(const DsStep(19, 22), color: Ds.hi)),
        Text(face.line, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
      ],
    );

    return Press(
      onPressed: onTap,
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: pressed ? Ds.raise : Ds.surf,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: wide
            ? Row(
                children: [
                  SizedBox(width: 120, height: 92, child: picture),
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: words)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 112, child: picture),
                  Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12), child: words),
                ],
              ),
      ),
    );
  }
}
