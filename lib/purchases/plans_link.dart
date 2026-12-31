import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ds/tokens.dart';
import '../ui/press.dart';
import 'plans_screen.dart';
import 'shelf.dart';

/// The way from a notice that something is locked or used up to where it is
/// bought. Draws nothing while the app has nothing to sell.
class PlansLink extends ConsumerWidget {
  const PlansLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(storeShelfProvider).value?.open ?? false)) return const SizedBox.shrink();
    return Press(
      onPressed: () {
        final navigator = Navigator.of(context);
        navigator.pop();
        navigator.push(MaterialPageRoute<void>(builder: (_) => const PlansScreen()));
      },
      semanticLabel: 'See plans and credits',
      builder: (context, pressed) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'See plans and credits',
          style: DsStyle.ui(DsText.body, color: pressed ? Ds.hi : Ds.accent, weight: FontWeight.w600),
        ),
      ),
    );
  }
}
