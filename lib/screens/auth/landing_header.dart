import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../../ui/text.dart';

/// The opening screen's top line: the suite's mark and name, and the way in
/// for someone who already has an account. `mark.svg` is a copy of the desk's
/// icon, written by `tool/build_icons.mjs`.
class LandingHeader extends StatelessWidget {
  const LandingHeader({super.key, required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 6, 16, 6),
    child: Row(
      children: [
        SvgPicture.asset('assets/landing/mark.svg', width: 30, height: 30, excludeFromSemantics: true),
        const SizedBox(width: 10),
        Expanded(
          // Shrinks rather than breaks under a phone's largest text sizes.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('Ghostkey', style: DsStyle.prose(const DsStep(23, 30))),
                const SizedBox(width: 10),
                const Eyebrow('studio', semibold: false),
              ],
            ),
          ),
        ),
        Press(
          onPressed: onSignIn,
          builder: (context, pressed) => Container(
            height: DsGeom.row,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: Text(
              'Sign in',
              style: DsStyle.ui(DsText.body, color: pressed ? Ds.accent200 : Ds.accent300, weight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );
}
