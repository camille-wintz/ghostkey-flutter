import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/text.dart';

/// One way into a new map: a kicker, a title, a soft line, its buttons, and
/// a large ghosted glyph in the corner. The lit one glows.
class MapStartCard extends StatelessWidget {
  const MapStartCard({
    super.key,
    required this.glyph,
    required this.kicker,
    required this.title,
    required this.blurb,
    required this.actions,
    this.lit = false,
  });
  final String glyph;
  final String kicker;
  final String title;
  final String blurb;
  final List<Widget> actions;
  final bool lit;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: title,
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: lit ? Ds.raise : Ds.veilHi,
        borderRadius: BorderRadius.circular(DsGeom.radius),
        boxShadow: lit ? [BoxShadow(color: Ds.accentMix(30), blurRadius: 18)] : null,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -36,
            right: 4,
            child: ExcludeSemantics(
              child: Text(
                glyph,
                style: TextStyle(
                  fontFamily: DsFonts.prose,
                  fontSize: 150,
                  height: 1,
                  color: lit ? Ds.accentMix(10) : Ds.veil,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(kicker),
                const SizedBox(height: 6),
                Text(title, style: DsStyle.prose(DsText.title, color: Ds.hi)),
                const SizedBox(height: 6),
                Text(blurb, style: DsStyle.prose(DsText.body, color: Ds.soft)),
                const SizedBox(height: 16),
                Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
