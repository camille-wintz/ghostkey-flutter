import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import '../server/dto/store.dart';
import '../ui/button.dart';
import '../ui/surface.dart';
import '../ui/text.dart';

/// One plan as the store sells it: its name, the week it buys, its price, and
/// the way onto it. [lit] on the one worth looking at first.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.offer,
    required this.price,
    required this.lit,
    required this.busy,
    required this.onBuy,
    this.note,
  });

  final StoreOffer offer;

  /// Null until the store has answered, or when it doesn't know the product.
  final String? price;
  final bool lit;
  final bool busy;

  /// Null while something else is being bought.
  final VoidCallback? onBuy;

  /// What is already settled about this plan, said in place of a button.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final current = offer.refusal == StoreRefusal.current;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: BrandTitle(offer.label)),
            if (price != null) UiText('$price / month', color: Ds.hi, weight: FontWeight.w600),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${offer.credits} credits, fresh every week',
          style: DsStyle.prose(DsText.prose, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
        ),
        if (current) ...[
          const SizedBox(height: 14),
          UiText("You're on this one", step: DsText.ui, color: Ds.accent, weight: FontWeight.w600),
        ] else if (note case final note?) ...[
          const SizedBox(height: 14),
          UiText(note, step: DsText.ui, color: Ds.accent, weight: FontWeight.w600),
        ] else if (offer.refusal == null) ...[
          const SizedBox(height: 16),
          GkButton(
            label: switch (offer.move) {
              PlanMove.start => 'Get ${offer.label}',
              PlanMove.upgrade => 'Move up to ${offer.label}',
              PlanMove.downgrade => 'Move down to ${offer.label}',
              PlanMove.keep => 'Stay on ${offer.label}',
            },
            wide: true,
            lit: lit,
            variant: lit ? ButtonVariant.primary : ButtonVariant.outline,
            busy: busy,
            disabled: price == null || onBuy == null,
            onPressed: onBuy,
          ),
          if (_terms case final terms?) ...[const SizedBox(height: 10), UiText(terms, step: DsText.ui, color: Ds.low)],
        ],
      ],
    );
    return lit
        ? LitSurface(padding: const EdgeInsets.all(20), child: body)
        : Surface(padding: const EdgeInsets.all(20), child: body);
  }

  String? get _terms => switch (offer.move) {
    PlanMove.start => 'Renews every month until you cancel.',
    PlanMove.upgrade => 'You pay the difference for the rest of this month now, and it starts right away.',
    PlanMove.downgrade => 'You keep your plan until the month you paid for ends.',
    PlanMove.keep => 'Nothing to pay today. It renews every month, as before.',
  };
}
