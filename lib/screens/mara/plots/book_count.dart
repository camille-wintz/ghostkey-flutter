import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/button.dart';
import '../../../ui/room_bar_action.dart';
import '../../../ui/text.dart';

/// How many books a series is plotted for: one big figure, a step either way.
class BookCount extends StatelessWidget {
  const BookCount({
    super.key,
    required this.count,
    required this.min,
    required this.max,
    required this.onChange,
    required this.onDone,
  });
  final int count;
  final int min;
  final int max;
  final ValueChanged<int> onChange;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _step(count > min, LucideIcons.minus, 'One book fewer', () => onChange(count - 1)),
            SizedBox(
              width: 120,
              child: Semantics(
                liveRegion: true,
                child: BrandTitle('$count', size: BrandTitleSize.hero, align: TextAlign.center),
              ),
            ),
            _step(count < max, LucideIcons.plus, 'One book more', () => onChange(count + 1)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      GkButton(wide: true, label: 'Continue', onPressed: onDone),
    ],
  );

  Widget _step(bool shown, IconData icon, String label, VoidCallback onPressed) => shown
      ? RoomBarAction(icon: icon, semanticLabel: label, onPressed: onPressed)
      : const SizedBox(width: DsGeom.row, height: DsGeom.row);
}
