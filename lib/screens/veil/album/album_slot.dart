import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';
import '../../../veil/album_pages.dart';
import 'album_ink.dart';
import 'album_mount.dart';

/// An empty mount, taped in and waiting: the place the next picture goes. A
/// press opens the library.
class AlbumSlot extends StatelessWidget {
  const AlbumSlot({super.key, required this.label, required this.maxWidth, required this.onPressed, this.busy = false});
  final String label;
  final double maxWidth;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final width = math.min(234.0, maxWidth);
    return Press(
      onPressed: onPressed,
      enabled: !busy,
      semanticLabel: label,
      builder: (context, pressed) => Transform.rotate(
        angle: 0.8 * math.pi / 180,
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [
              ...AlbumInk.lie,
              if (pressed) BoxShadow(color: AlbumInk.accentGlow(0.4), blurRadius: 18),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AlbumMount(frame: slotFrame, width: width, ground: AlbumInk.surf, glossy: false),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: DsStyle.prose(
                    const DsStep(16, 22),
                    color: pressed ? AlbumInk.hi : AlbumInk.mid,
                  ).copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
