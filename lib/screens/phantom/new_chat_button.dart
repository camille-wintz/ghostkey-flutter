import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ui/button.dart';

/// The list's one press, with the room's ghost holding on to its top edge.
class NewChatButton extends StatelessWidget {
  const NewChatButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  /// How far the ghost stands over the button, which the list scrolls clear of.
  static const double ghost = 42;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      GkButton(
        label: 'New conversation',
        wide: true,
        lit: true,
        leading: const Icon(LucideIcons.plus, size: 18),
        onPressed: onPressed,
      ),
      Positioned(
        right: 28,
        top: -ghost,
        child: IgnorePointer(
          child: SvgPicture.asset('assets/phantom/peek.svg', width: 76, height: 54, excludeFromSemantics: true),
        ),
      ),
    ],
  );
}
