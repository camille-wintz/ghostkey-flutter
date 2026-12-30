import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_marks.dart';
import '../../ui/press.dart';

/// Someone on the map, as the panel names them: the face they have on it and
/// their name. Pressing follows them; the one followed sits on their colour.
class PersonButton extends StatelessWidget {
  const PersonButton({
    super.key,
    required this.name,
    required this.face,
    required this.followed,
    required this.onPressed,
  });
  final String name;
  final MapFace face;
  final bool followed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: followed,
    child: Press(
      onPressed: onPressed,
      semanticLabel: 'Follow $name',
      builder: (context, pressed) => AnimatedContainer(
        duration: DsMotion.duration,
        height: DsGeom.row,
        padding: EdgeInsets.symmetric(horizontal: followed ? 10 : 0),
        decoration: BoxDecoration(
          color: followed ? face.color.withValues(alpha: 0.18) : null,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 7,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: face.color, shape: BoxShape.circle),
              child: Text(
                face.letter,
                style: DsStyle.ui(const DsStep(12, 14), color: Ds.panel, weight: FontWeight.w700),
              ),
            ),
            Text(
              name,
              style: DsStyle.ui(
                const DsStep(14, 20),
                color: followed || pressed ? Ds.hi : Ds.soft,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
