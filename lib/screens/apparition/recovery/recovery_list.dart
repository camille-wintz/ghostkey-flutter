import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../server/errors.dart';
import '../../../ui/state_screen.dart';
import '../home/soft_line.dart';

/// A list of things that can come back, whichever state its read is in: the
/// sentence that says what is kept, then a card each.
class RecoveryList<T> extends StatelessWidget {
  const RecoveryList({
    super.key,
    required this.read,
    required this.failed,
    required this.empty,
    required this.emptyDetail,
    required this.lead,
    required this.onRetry,
    required this.itemBuilder,
  });

  final AsyncValue<List<T>> read;

  /// What to say when the read was refused.
  final String failed;
  final String empty;
  final String emptyDetail;

  /// The line over the cards.
  final String lead;
  final VoidCallback onRetry;
  final Widget Function(BuildContext context, T item) itemBuilder;

  @override
  Widget build(BuildContext context) => read.when(
    skipLoadingOnReload: true,
    loading: () => const StateScreen(spinner: true, message: 'Looking…'),
    error: (e, _) => StateScreen(message: failed, detail: messageFor(e), actionLabel: 'Try again', onAction: onRetry),
    data: (items) => items.isEmpty
        ? StateScreen(message: empty, detail: emptyDetail)
        : ListView.separated(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.paddingOf(context).bottom + 24),
            itemCount: items.length + 1,
            separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 18 : 10),
            itemBuilder: (context, i) => i == 0 ? SoftLine(lead) : itemBuilder(context, items[i - 1]),
          ),
  );
}
