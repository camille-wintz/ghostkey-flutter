import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ds/tokens.dart';

/// The drawing at the head of a row in the chat list: a file of
/// `assets/phantom/emblems/`, at the house corner.
class EmblemTile extends StatelessWidget {
  const EmblemTile(this.name, {super.key, this.size = 48});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(DsGeom.radius * size / 48),
    child: SvgPicture.asset('assets/phantom/emblems/$name.svg', width: size, height: size, excludeFromSemantics: true),
  );
}
