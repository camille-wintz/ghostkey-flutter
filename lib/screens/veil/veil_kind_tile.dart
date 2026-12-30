import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/press.dart';

/// One kind of card as a door on Veil's front page: its picture, its name and
/// a line on what is behind it. [wide] lays the picture beside the words.
///
/// The pictures are the design's own files (`assets/veil/`, the same ones the
/// phone web draws), dark in every theme as a card's art is.
class VeilKindTile extends StatelessWidget {
  const VeilKindTile({super.key, required this.type, required this.onTap, this.wide = false});
  final BibleEntityType type;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final (:name, :line, :art) = _face(type);
    final picture = SvgPicture.asset('assets/veil/$art.svg', fit: BoxFit.cover, excludeFromSemantics: true);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(name, style: DsStyle.prose(const DsStep(19, 22), color: Ds.hi)),
        Text(line, style: DsStyle.ui(DsText.ui, color: Ds.mid)),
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

({String name, String line, String art}) _face(BibleEntityType type) => switch (type) {
  BibleEntityType.character => (name: 'Characters', line: 'Who they are, and why', art: 'characters'),
  BibleEntityType.place => (name: 'Places', line: 'Where it all happens', art: 'places'),
  BibleEntityType.magic => (name: 'Magic', line: 'Rules, costs, limits', art: 'magic'),
  BibleEntityType.creature => (
    name: 'Creatures & peoples',
    line: 'What walks the night',
    art: 'creatures-and-peoples',
  ),
  BibleEntityType.organization => (name: 'Organizations', line: 'Packs, courts, orders', art: 'organizations'),
  BibleEntityType.language => (name: 'Languages', line: 'Tongues and scripts', art: 'languages'),
  BibleEntityType.term => (name: 'Terms', line: 'The words only your world uses', art: 'terms'),
};
