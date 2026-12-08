import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../ds/tokens.dart';
import '../../ui/press.dart';
import '../../veil/providers.dart';
import 'entity_initial.dart';

/// The entity's portrait at the top of its page: a lit circle, centred over
/// the name. With no picture it keeps the same circle with the initial in
/// it — the desk's `BiblePortraitView` — so every page has the same shape.
/// While editing it is the portrait's door ([onEdit]): the portrait with a
/// pencil on it, or an empty circle that asks for one. Every picture comes
/// from the series' media library.
class EntityHeroPortrait extends StatelessWidget {
  const EntityHeroPortrait({
    super.key,
    required this.seriesId,
    required this.assetId,
    required this.name,
    this.onEdit,
    this.busy = false,
  });
  final String? seriesId;
  final String? assetId;

  /// Whose initial stands in for a missing picture.
  final String name;
  final VoidCallback? onEdit;

  /// A portrait is being put on — a photo uploading, the card re-reading.
  final bool busy;

  static const double _size = 200;

  @override
  Widget build(BuildContext context) {
    final url = seriesAssetUrl(seriesId, assetId);
    final onEdit = this.onEdit;
    final initial = EntityInitial(name: name, size: 128, lit: true);
    final face = switch ((url, onEdit)) {
      (final String url, _) => Image.network(url, fit: BoxFit.cover, errorBuilder: (context, _, _) => initial),
      (null, null) => initial,
      (null, _) => ColoredBox(
        color: Ds.surf,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.imagePlus, size: 26, color: Ds.low),
            const SizedBox(height: 8),
            Text('Add a portrait', style: DsStyle.ui(DsText.ui, color: Ds.mid)),
          ],
        ),
      ),
    };

    final circle = SizedBox.square(
      dimension: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Light the portrait gives off, never a shadow under it.
                boxShadow: url == null ? null : [BoxShadow(color: Ds.accentMix(18), blurRadius: 56)],
              ),
              child: ClipOval(child: face),
            ),
          ),
          if (busy)
            Positioned.fill(
              child: ClipOval(
                child: ColoredBox(
                  color: const Color(0x99000000),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Ds.accent),
                    ),
                  ),
                ),
              ),
            )
          else if (url != null && onEdit != null)
            Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Ds.panel,
                  border: Border.all(color: Ds.edgeHi),
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.pencil, size: 14, color: Ds.soft),
              ),
            ),
        ],
      ),
    );

    return Center(
      child: onEdit == null
          ? circle
          : Press(
              onPressed: busy ? null : onEdit,
              semanticLabel: url == null ? 'Add a portrait' : 'Change the portrait',
              builder: (context, pressed) =>
                  AnimatedOpacity(duration: DsMotion.duration, opacity: pressed ? 0.8 : 1, child: circle),
            ),
    );
  }
}
