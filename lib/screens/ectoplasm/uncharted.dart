import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import 'map_frame.dart';
import 'map_picture.dart';

/// The corner of a map by night, its compass lit: what stands behind a room
/// with no map in it yet.
class UnchartedCorner extends StatelessWidget {
  const UnchartedCorner({super.key});

  static const image = AssetImage('assets/ectoplasm/uncharted.jpg');

  /// The picture's size, and where the compass is on it.
  static const _size = Size(260, 274);
  static const _compass = Offset(98, 175);

  /// The part of its width a phone shows; a wider page shows more of it.
  static const _across = 206.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = (box.maxWidth / _across).clamp(0.0, 3.2);
      final size = _size * scale;
      return Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: box.maxWidth,
          height: size.height,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: size.width,
              maxWidth: size.width,
              child: MapPictureView(
                image: image,
                size: size,
                night: true,
                lights: [(at: _compass * scale, radius: 100 * scale)],
                fadeTop: 0,
                fadeBottom: 0.3,
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// The room before its first map.
class Uncharted extends StatelessWidget {
  const Uncharted({super.key, required this.title, required this.onMake, required this.onBack});
  final String title;
  final VoidCallback onMake;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final edges = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        const Positioned.fill(child: UnchartedCorner()),
        Positioned(
          left: 24,
          right: 24,
          bottom: edges.bottom + 28,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              // One line on any phone: a second would climb onto the compass.
              Semantics(
                header: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Uncharted, for now', maxLines: 1, style: DsStyle.prose(DsText.display)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Your chapters already say where things are. Let them draw the map, or photograph the one in your notebook.',
                  style: DsStyle.ui(const DsStep(16, 26), color: Ds.soft),
                ),
              ),
              GkButton(
                label: 'Draw it from the book',
                wide: true,
                lit: true,
                leading: const Icon(LucideIcons.bookOpen, size: 18),
                onPressed: onMake,
              ),
              GkButton(
                label: 'Photograph my sketch',
                variant: ButtonVariant.outline,
                wide: true,
                leading: const Icon(LucideIcons.camera, size: 18),
                onPressed: onMake,
              ),
            ],
          ),
        ),
        Positioned(
          left: 6,
          right: 16,
          top: edges.top + 4,
          child: MapHeader(title: title, onBack: onBack, backLabel: 'Back to the book'),
        ),
      ],
    );
  }
}
