import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import 'album_ink.dart';

/// The empty album's facing page: what it is for, and the two ways to fill
/// it, the chapter first.
class AlbumInvite extends StatelessWidget {
  const AlbumInvite({
    super.key,
    required this.name,
    required this.onDraw,
    required this.onLibrary,
    this.adding = false,
  });
  final String name;
  final VoidCallback onDraw;
  final VoidCallback onLibrary;
  final bool adding;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 260),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            "$name's album is empty",
            textAlign: TextAlign.center,
            style: DsStyle.prose(DsText.title, color: AlbumInk.hi, weight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Pick a chapter and see a moment from it drawn, or bring pictures you already have.',
          textAlign: TextAlign.center,
          style: DsStyle.prose(const DsStep(16, 22), color: AlbumInk.soft),
        ),
        const SizedBox(height: 16),
        GkButton(
          label: 'Draw from a chapter',
          leading: Icon(LucideIcons.penLine, size: 16, color: Ds.accent),
          onPressed: onDraw,
        ),
        const SizedBox(height: 8),
        GkButton(
          label: 'Add from library',
          variant: ButtonVariant.outline,
          busy: adding,
          leading: Icon(LucideIcons.imagePlus, size: 16, color: Ds.soft),
          onPressed: onLibrary,
        ),
      ],
    ),
  );
}
