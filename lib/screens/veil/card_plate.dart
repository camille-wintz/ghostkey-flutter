import 'package:flutter/widgets.dart';

import '../../ds/tokens.dart';

/// The title plate on a cast card, face or back: the card's own dark inside a
/// double gold line, so the name reads over any picture. The desk's
/// `CardPlate`. [step] scales it with the card it sits on.
class CardPlate extends StatelessWidget {
  const CardPlate({super.key, required this.name, this.step = const DsStep(14, 18)});

  final String name;
  final DsStep step;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: Ds.card,
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: Ds.cardGoldMix(30)),
    ),
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: step.size > 12 ? 4 : 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: Ds.cardGoldMix(55)),
      ),
      child: Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: DsStyle.prose(step, weight: FontWeight.w500, color: Ds.cardInk),
      ),
    ),
  );
}
