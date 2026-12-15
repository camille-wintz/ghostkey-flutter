import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../server/dto/bible.dart';
import '../../../ui/press.dart';

/// One moment the chapter offers: the shape it would be drawn in, and what
/// it is of. The chosen one is lit.
class MomentRow extends StatelessWidget {
  const MomentRow({super.key, required this.moment, required this.chosen, required this.onChoose});
  final ChapterMoment moment;
  final bool chosen;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final (w, h) = switch (moment.shape) {
      MomentShape.landscape => (34.0, 24.0),
      MomentShape.square => (28.0, 28.0),
      MomentShape.portrait => (24.0, 32.0),
    };
    return Semantics(
      selected: chosen,
      child: Press(
        onPressed: onChoose,
        semanticLabel: moment.caption,
        builder: (context, pressed) => AnimatedContainer(
          duration: DsMotion.duration,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: chosen ? Ds.surf : (pressed ? Ds.veilHi : Ds.veil),
            borderRadius: BorderRadius.circular(DsGeom.radius),
            border: chosen ? Border.all(color: Ds.accent, width: 2) : null,
            boxShadow: chosen ? [BoxShadow(color: Ds.accentMix(35), blurRadius: 18)] : null,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Center(
                  child: Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      color: chosen ? Ds.accent : Ds.raise,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(moment.caption, style: DsStyle.prose(const DsStep(19, 26), color: Ds.hi)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
