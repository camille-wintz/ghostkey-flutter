import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../veil/chapter_runs.dart';

/// One stretch of chapters on the entity page's chapter line: its numbers on
/// the line and its name beside them — the desk's `BibleChapterRun`. A run of
/// several is lit and its stretch of line glows; a lone chapter stays quiet;
/// a long absence before it is said in words, on a dotted stretch.
///
/// On the phone the numbers are a mark, not a button: no other room opens a
/// chapter in Apparition from outside it yet.
class ChapterRunRow extends StatelessWidget {
  const ChapterRunRow({super.key, required this.run, this.last = false});
  final ChapterRun run;

  /// The line's end: no stretch of line runs on under it.
  final bool last;

  static const double _rail = 72;

  @override
  Widget build(BuildContext context) {
    final lit = run.length > 1;
    final away = run.awayBefore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (away > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(
                  width: _rail,
                  child: Center(
                    child: Column(
                      children: [
                        for (var i = 0; i < 6; i++)
                          Container(
                            width: 2,
                            height: 2,
                            margin: const EdgeInsets.symmetric(vertical: 1),
                            decoration: BoxDecoration(color: Ds.edgeHi, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  '$away chapters away',
                  style: DsStyle.ui(DsText.ui, color: Ds.low).copyWith(height: 20 / 13),
                ),
              ],
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _rail,
              child: Column(
                children: [
                  Container(
                    height: 28,
                    constraints: const BoxConstraints(minWidth: 52),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lit ? Ds.accentMix(16) : null,
                      border: Border.all(color: lit ? Ds.accentMix(55) : Ds.edgeHi),
                      borderRadius: BorderRadius.circular(DsGeom.radius),
                      boxShadow: lit ? [BoxShadow(color: Ds.accentMix(28), blurRadius: 14, spreadRadius: -2)] : null,
                    ),
                    child: Text(
                      run.range,
                      style: DsStyle.ui(
                        const DsStep(12, 16),
                        weight: FontWeight.w600,
                        color: lit ? Ds.accent : Ds.soft,
                      ),
                    ),
                  ),
                  if (!last) ...[
                    const SizedBox(height: 4),
                    Container(
                      width: 2,
                      height: lit ? math.min(24 + run.length * 8, 96).toDouble() : 8,
                      decoration: BoxDecoration(
                        color: lit ? Ds.accent : Ds.edgeHi,
                        borderRadius: BorderRadius.circular(1),
                        boxShadow: lit ? [BoxShadow(color: Ds.accentMix(42), blurRadius: 8)] : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  run.name,
                  style: DsStyle.ui(
                    DsText.ui,
                    weight: lit ? FontWeight.w600 : FontWeight.w400,
                    color: lit ? Ds.hi : Ds.mid,
                  ).copyWith(height: 20 / 13),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
