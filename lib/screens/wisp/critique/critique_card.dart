import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/dot.dart';
import '../../../ui/text.dart';

/// The lit card a critique sits on: a bloom of the accent in one corner, an
/// optional figure ghosted behind, its label beside a dot, and the rest.
class CritiqueCard extends StatelessWidget {
  const CritiqueCard({super.key, required this.label, required this.children, this.ghost});
  final String label;
  final List<Widget> children;

  /// A large faded mark behind the card — the chapter's number.
  final String? ghost;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(DsGeom.radius),
    child: Container(
      color: Ds.surf,
      child: Stack(
        children: [
          Positioned(
            left: -60,
            bottom: -90,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Ds.accentMix(14), Ds.accentMix(0)]),
                ),
              ),
            ),
          ),
          if (ghost case final ghost?)
            Positioned(
              top: -28,
              right: -6,
              child: ExcludeSemantics(
                child: Text(
                  ghost,
                  style: DsStyle.prose(const DsStep(220, 220), color: Ds.veilHi.withValues(alpha: 0.06)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Dot(),
                    const SizedBox(width: 8),
                    Eyebrow(label, color: Ds.accent300),
                  ],
                ),
                const SizedBox(height: 14),
                ...children,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
