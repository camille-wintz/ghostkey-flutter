import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../server/dto/bible.dart';

/// The interview's sitting so far, as a row of dots: gold for an answer (the
/// colour of words that counted), dim for a skip, and the accent, lit, for
/// the question being asked. Only the newest fit, as on the desk.
///
/// Given [place] (the guided sitting), the dots are its beats, known ahead:
/// gold behind, the accent on the one being asked, dim ahead, the light
/// beats smaller.
class InterviewDots extends StatelessWidget {
  const InterviewDots({super.key, required this.trail, this.place});
  final List<bool> trail;
  final InterviewPlace? place;

  static const _shown = 11;

  @override
  Widget build(BuildContext context) {
    if (place case final place?) {
      return ExcludeSemantics(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, light) in place.lightBeats.indexed)
              i == place.beat
                  ? _Dot(Ds.accent, glow: true, size: light ? 8 : 10)
                  : _Dot(i < place.beat ? Ds.attention : Ds.faint, glow: i < place.beat, size: light ? 6 : 9),
          ],
        ),
      );
    }
    final recent = trail.length > _shown ? trail.sublist(trail.length - _shown) : trail;
    return ExcludeSemantics(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final answered in recent) _Dot(answered ? Ds.attention : Ds.faint, glow: answered),
          _Dot(Ds.accent, glow: true, size: 10),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color, {required this.glow, this.size = 8});
  final Color color;
  final bool glow;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: glow ? [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 8)] : null,
    ),
  );
}
