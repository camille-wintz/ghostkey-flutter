import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';

/// While wiring: what to tap, and the way out.
class WiringBanner extends StatelessWidget {
  const WiringBanner({super.key, required this.onCancel});
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
    decoration: BoxDecoration(
      color: Ds.raise,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: Ds.accentMix(30), blurRadius: 16)],
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Tap the idea to wire it under.',
            style: DsStyle.ui(DsText.body, color: Ds.hi, weight: FontWeight.w600),
          ),
        ),
        GkButton(label: 'Cancel', variant: ButtonVariant.outline, onPressed: onCancel),
      ],
    ),
  );
}
