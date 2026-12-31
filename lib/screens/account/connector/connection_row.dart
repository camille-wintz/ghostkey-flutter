import 'package:flutter/material.dart';

import '../../../access/plans.dart';
import '../../../ds/tokens.dart';
import '../../../server/dto/connector.dart';
import '../../../ui/button.dart';
import '../../../ui/dot.dart';
import '../../../ui/surface.dart';
import '../../../ui/text.dart';

/// One connected app: a lit dot, its name, how long it has been in, and the
/// way to put it out.
class ConnectionRow extends StatelessWidget {
  const ConnectionRow({super.key, required this.connection, required this.busy, required this.onDisconnect});
  final Connection connection;
  final bool busy;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) => Surface(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Dot(color: Ds.done),
            const SizedBox(width: 10),
            Expanded(
              child: UiText(connection.name, color: Ds.hi, weight: FontWeight.w600, maxLines: 1),
            ),
          ],
        ),
        const SizedBox(height: 4),
        UiText(
          'Connected ${formatBillingDate(connection.connectedAt)} · '
          'last used ${formatBillingDate(connection.lastUsedAt)}',
          step: DsText.ui,
          color: Ds.mid,
        ),
        const SizedBox(height: 12),
        GkButton(label: 'Disconnect', wide: true, variant: ButtonVariant.outline, busy: busy, onPressed: onDisconnect),
      ],
    ),
  );
}
