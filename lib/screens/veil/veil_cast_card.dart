import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';
import '../../ui/press.dart';
import '../../veil/providers.dart';
import '../../veil/roster.dart';
import 'entity_initial.dart';

/// One character in the roster, as a portrait with the name under it — the
/// desk's `BiblePortraitCard`, two to a row. A character with no portrait
/// keeps the same frame with their initial in it, so the cast stays a grid
/// and the gap reads as a picture still to be drawn. The summary is the
/// dossier's opening sentence, cut at two lines; no dossier, no line.
///
/// Pressed is the desk's hover: the rim turns to the accent and the frame
/// lifts a little.
class VeilCastCard extends StatelessWidget {
  const VeilCastCard({super.key, required this.entity, required this.seriesId, required this.onOpen});

  final BibleEntity entity;
  final String? seriesId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final name = titleCase(entity.name);
    final summary = dossierSummary(entity.notes);
    final url = seriesAssetUrl(seriesId, entity.imageAssetId);
    return Press(
      onPressed: onOpen,
      semanticLabel: name,
      builder: (context, pressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedSlide(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
            offset: Offset(0, pressed ? -0.01 : 0),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: Ds.void_,
                  border: Border.all(color: pressed ? Ds.accentMix(55) : Ds.edgeHi),
                  borderRadius: BorderRadius.circular(DsGeom.radius),
                ),
                clipBehavior: Clip.antiAlias,
                child: url == null
                    ? EntityInitial(name: name, size: 48)
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (context, _, _) => EntityInitial(name: name, size: 48),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            textAlign: TextAlign.center,
            style: DsStyle.prose(const DsStep(17, 21), weight: FontWeight.w600, color: Ds.hi),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              summary,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DsStyle.ui(const DsStep(12, 16), color: Ds.mid),
            ),
          ],
        ],
      ),
    );
  }
}
