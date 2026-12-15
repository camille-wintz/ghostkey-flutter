import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/press.dart';

/// Which two pages the album is open on, and the turns either way.
class AlbumPager extends StatelessWidget {
  const AlbumPager({super.key, required this.spread, required this.spreads, required this.pages, required this.onTurn});
  final int spread;
  final int spreads;
  final int pages;
  final ValueChanged<int> onTurn;

  @override
  Widget build(BuildContext context) {
    final from = spread * 2 + 1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Turn(
          icon: LucideIcons.chevronLeft,
          label: 'Previous pages',
          onPressed: spread > 0 ? () => onTurn(spread - 1) : null,
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              'Pages $from and ${from + 1} of $pages',
              style: DsStyle.prose(
                const DsStep(16, 22),
                color: Ds.mid,
              ).copyWith(fontStyle: FontStyle.italic, fontFeatures: const [FontFeature.tabularFigures()]),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(width: 12),
        _Turn(
          icon: LucideIcons.chevronRight,
          label: 'Next pages',
          onPressed: spread < spreads - 1 ? () => onTurn(spread + 1) : null,
        ),
      ],
    );
  }
}

class _Turn extends StatelessWidget {
  const _Turn({required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onPressed,
    semanticLabel: label,
    builder: (context, pressed) => Opacity(
      opacity: onPressed == null ? 0.35 : 1,
      child: Container(
        width: DsGeom.row,
        height: DsGeom.row,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pressed ? Ds.veilHi : Ds.veil,
          borderRadius: BorderRadius.circular(DsGeom.radius),
        ),
        child: Icon(icon, size: 18, color: Ds.soft),
      ),
    ),
  );
}
