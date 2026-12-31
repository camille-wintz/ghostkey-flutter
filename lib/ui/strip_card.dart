import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import 'press.dart';
import 'strip_night.dart';

/// A card whose picture is a strip drawn in the thing's own colour, over its
/// name, one fact and what on it is still open: a timeline, a plot.
class StripCard extends StatelessWidget {
  const StripCard({
    super.key,
    required this.strip,
    required this.name,
    required this.fact,
    required this.colour,
    required this.ring,
    required this.onOpen,
    required this.onHold,
    this.open,
  });
  final CustomPainter strip;
  final String name;
  final String fact;

  /// What is still open on it ("3 to fill"), beside an open mark as the strip
  /// draws one; null when nothing is.
  final String? open;
  final Color colour;

  /// How thick the strip draws an open mark's ring.
  final double ring;
  final VoidCallback onOpen;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) => Press(
    onPressed: onOpen,
    onLongPress: onHold,
    semanticLabel: [name, fact, ?open].join(', '),
    builder: (context, pressed) => AnimatedContainer(
      duration: DsMotion.duration,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: pressed ? Ds.raise : Ds.surf,
        borderRadius: BorderRadius.circular(DsGeom.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: stripHeight,
            child: CustomPaint(painter: strip),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DsStyle.prose(const DsStep(19, 24), weight: FontWeight.w600),
                ),
                Row(
                  children: [
                    Expanded(child: _Fact(fact)),
                    if (open case final open?) ...[
                      const SizedBox(width: 12),
                      Container(
                        width: 5 + 2 * ring,
                        height: 5 + 2 * ring,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: colour, width: ring),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _Fact(open),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: DsStyle.ui(DsText.ui, color: Ds.mid).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );
}
