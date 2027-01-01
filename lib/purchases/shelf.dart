import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../server/billing/api.dart' as billing;
import '../server/billing/store.dart' as api;
import '../server/dto/billing.dart';
import '../server/dto/store.dart';
import '../server/errors.dart';
import '../server/providers.dart';
import 'till.dart';

/// What this account may buy on this phone. Empty where the app sells nothing.
/// Dropped with the account, like every read of it.
final storeShelfProvider = FutureProvider<StoreShelf>((ref) async {
  final account = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (account == null || !ref.watch(tillProvider).here) return StoreShelf.empty;
  return api.getStoreShelf();
});

/// The store's own price for each product on the shelf.
final storePricesProvider = FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final account = ref.watch(sessionProvider.select((s) => s.user?.id));
  final shelf = await ref.watch(storeShelfProvider.future);
  if (account == null || !shelf.open) return const {};
  return ref.read(tillProvider).prices(shelf.sdkKey!, account, shelf.offers);
});

final storeSyncProvider = Provider<Future<StoreSync> Function()>((ref) => api.syncStorePurchases);

final planCancelProvider = Provider<Future<void> Function()>((ref) => billing.cancelAtPeriodEnd);

/// Read again what the account pays for. A plan can end while the app is open.
void rereadPlan(WidgetRef ref) {
  ref.invalidate(storeShelfProvider);
  ref.invalidate(subscriptionProvider);
}

/// Stop the renewal, and have the account say so before this returns. False
/// when the plan had already ended, so there was none to stop.
Future<bool> cancelPlan(WidgetRef ref) async {
  var stopped = true;
  try {
    await ref.read(planCancelProvider)();
  } on ServerError catch (e) {
    if (e.code != 'no_subscription') rethrow;
    stopped = false;
  }
  if (!ref.context.mounted) return stopped;
  rereadPlan(ref);
  await ref.read(subscriptionProvider.future);
  return stopped;
}

enum PurchaseOutcome {
  done,
  cancelled,
  pending,

  /// Paid, and the server could not be asked yet. It hears from the store by
  /// itself, so nothing is lost.
  arriving,

  /// Given back: another plan is already being paid for elsewhere.
  refunded,
}

/// Buy it, and have the account say so before this returns.
Future<PurchaseOutcome> buyOffer(WidgetRef ref, StoreOffer offer) async {
  final account = ref.read(sessionProvider).user!.id;
  final shelf = await ref.read(storeShelfProvider.future);
  final result = await ref.read(tillProvider).buy(shelf.sdkKey!, account, offer);
  return switch (result) {
    TillResult.cancelled => PurchaseOutcome.cancelled,
    TillResult.pending => PurchaseOutcome.pending,
    TillResult.paid => await settlePurchases(
      ref,
      // A move down shows only when the month ends.
      expecting: offer.move == PlanMove.downgrade ? null : offer.plan,
    ),
  };
}

/// Bring back what this phone's store account already paid for.
Future<PurchaseOutcome> restorePurchases(WidgetRef ref) async {
  final account = ref.read(sessionProvider).user!.id;
  final shelf = await ref.read(storeShelfProvider.future);
  await ref.read(tillProvider).restore(shelf.sdkKey!, account);
  return settlePurchases(ref);
}

/// After a visit to the store's own page, where a plan can be cancelled or
/// changed without us. The server's source hears of that late, so the phone
/// hands its purchases over first, which has them looked up again.
Future<void> settleStoreVisit(WidgetRef ref) async {
  final account = ref.read(sessionProvider).user?.id;
  if (account == null) return;
  try {
    final shelf = await ref.read(storeShelfProvider.future);
    if (shelf.sdkKey case final key?) await ref.read(tillProvider).restore(key, account);
  } catch (e) {
    debugPrint('[purchases] store visit not handed over: $e');
  }
  if (ref.context.mounted) await settlePurchases(ref);
}

/// Have the server read the store, then read the account again.
/// The store's news can be a moment behind the payment, so a plan just bought
/// ([expecting]) is asked about again before it is called late.
Future<PurchaseOutcome> settlePurchases(WidgetRef ref, {Plan? expecting}) async {
  final sync = ref.read(storeSyncProvider);
  try {
    for (var tries = 0; tries < 3; tries++) {
      if (tries > 0) await Future<void>.delayed(const Duration(seconds: 2));
      final found = await sync();
      if (found.refused) return PurchaseOutcome.refunded;
      if (expecting == null || found.plan == expecting) return PurchaseOutcome.done;
    }
    return PurchaseOutcome.arriving;
  } catch (e) {
    debugPrint('[purchases] sync failed: $e');
    return PurchaseOutcome.arriving;
  } finally {
    if (ref.context.mounted) {
      ref.invalidate(subscriptionProvider);
      ref.invalidate(accessProvider);
      ref.invalidate(quotaProvider);
      ref.invalidate(storeShelfProvider);
    }
  }
}
