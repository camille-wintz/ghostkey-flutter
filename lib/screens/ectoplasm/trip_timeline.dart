import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/trip_words.dart';
import '../../server/dto/maps.dart';

/// A trip from stop to stop, down the panel: each place, then how they go on
/// from it, over what, and how long it takes. A jump is dotted.
class TripTimeline extends StatelessWidget {
  const TripTimeline({super.key, required this.result});
  final MapTripResult result;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final f in result.fragments) ...[_Stop(f.from), _Part(fragment: f, unit: result.unit)],
      if (result.fragments.lastOrNull case final last?) _Stop(last.to),
    ],
  );
}

class _Stop extends StatelessWidget {
  const _Stop(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: Ds.accent, shape: BoxShape.circle),
      ),
      Expanded(
        child: Text(placeNameCase(name), style: DsStyle.prose(const DsStep(17, 24), weight: FontWeight.w500)),
      ),
    ],
  );
}

class _Part extends StatelessWidget {
  const _Part({required this.fragment, required this.unit});
  final MapTripFragment fragment;
  final MapUnit unit;

  @override
  Widget build(BuildContext context) {
    final f = fragment;
    final strong = DsStyle.ui(const DsStep(14, 20), color: Ds.soft, weight: FontWeight.w600);
    final quiet = DsStyle.ui(DsText.ui, color: Ds.mid);
    return CustomPaint(
      painter: _LinePainter(dotted: f.jump, color: Ds.accent600),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 42),
        child: Row(
          spacing: 12,
          children: [
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_sentence(f.way), style: strong),
                    if (!f.jump)
                      for (final leg in f.legs)
                        Text(
                          [
                            legWords(leg.ground, distanceWords(leg.distance, unit)),
                            if (leg.name case final name?) placeNameCase(name),
                          ].join(', '),
                          style: quiet,
                        ),
                    if (f.fords > 0) Text(f.fords == 1 ? '1 river to ford' : '${f.fords} rivers to ford', style: quiet),
                  ],
                ),
              ),
            ),
            Text(durationWords(f.days, fragmentHours(f)), style: strong.copyWith(color: Ds.hi)),
          ],
        ),
      ),
    );
  }

  static String _sentence(String way) => way.isEmpty ? way : way[0].toUpperCase() + way.substring(1);
}

/// The line between two stops, under their dots.
class _LinePainter extends CustomPainter {
  const _LinePainter({required this.dotted, required this.color});
  final bool dotted;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const x = 6.0;
    if (!dotted) {
      canvas.drawLine(const Offset(x, 0), Offset(x, size.height), pen);
      return;
    }
    for (var y = 3.0; y < size.height; y += 5) {
      canvas.drawCircle(Offset(x, y), 1.1, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.dotted != dotted || old.color != color;
}
