import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ectoplasm/map_lettering.dart';
import '../../ectoplasm/trip_draft.dart';
import '../../ui/press.dart';

/// A trip asked for as a sentence, "From … to … by …": each blank a press
/// that opens it, the open one lit.
class TripSentence extends StatelessWidget {
  const TripSentence({super.key, required this.draft, required this.onOpen});
  final TripDraftState draft;
  final ValueChanged<TripSlot> onOpen;

  static final TextStyle _type = DsStyle.prose(const DsStep(26, 38));

  static String _end(TripEnd? end) =>
      // A dot's words are a phrase, not a name.
      end == null ? 'somewhere' : (end.at == null ? placeNameCase(end.name) : end.name);

  @override
  Widget build(BuildContext context) {
    final how = draft.how.trim();
    return Text.rich(
      TextSpan(
        style: _type,
        children: [
          const TextSpan(text: 'From '),
          _blank(TripSlot.from, _end(draft.from)),
          const TextSpan(text: ' to '),
          _blank(TripSlot.to, _end(draft.to)),
          const TextSpan(text: ' by '),
          _blank(TripSlot.how, how.isEmpty ? 'whatever the book says' : how),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }

  WidgetSpan _blank(TripSlot slot, String words) {
    final open = draft.slot == slot;
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: Press(
        onPressed: () => onOpen(slot),
        builder: (context, pressed) => open
            ? Container(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
                decoration: BoxDecoration(
                  color: Ds.accentMix(20),
                  borderRadius: BorderRadius.circular(DsGeom.radius),
                  boxShadow: [BoxShadow(color: Ds.accentMix(45), blurRadius: 18, blurStyle: BlurStyle.outer)],
                ),
                child: Text(words, style: _type.copyWith(color: Ds.accent200)),
              )
            : Text(
                words,
                style: _type.copyWith(
                  color: pressed ? Ds.accent200 : Ds.accent,
                  decoration: TextDecoration.underline,
                  decorationColor: Ds.accent,
                  decorationThickness: 1,
                ),
              ),
      ),
    );
  }
}
