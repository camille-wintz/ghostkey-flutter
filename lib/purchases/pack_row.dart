import 'package:flutter/material.dart';

import '../ds/tokens.dart';
import '../server/dto/store.dart';
import '../ui/button.dart';
import '../ui/text.dart';

/// A pack of credits: how many, and its price as the button that buys it.
class PackRow extends StatelessWidget {
  const PackRow({super.key, required this.offer, required this.price, required this.busy, required this.onBuy});

  final StoreOffer offer;
  final String? price;
  final bool busy;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${offer.credits}',
              style: DsStyle.prose(DsText.title, color: Ds.hi, weight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            UiText('credits', step: DsText.ui, color: Ds.mid),
          ],
        ),
      ),
      GkButton(
        label: price ?? '…',
        semanticLabel: price == null ? null : 'Buy ${offer.credits} credits for $price',
        variant: ButtonVariant.outline,
        busy: busy,
        disabled: price == null || onBuy == null,
        onPressed: onBuy,
      ),
    ],
  );
}
