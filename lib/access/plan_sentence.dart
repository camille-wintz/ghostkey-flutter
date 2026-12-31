import '../server/dto/billing.dart';
import 'plans.dart';

/// What put the account on its plan, in a line; null when there is nothing to
/// say. The words of the desk's `billingSentence`, except that a failed renewal
/// points at no purchase.
String? planSentence(SubscriptionSnapshot? snapshot) {
  if (snapshot == null) return null;
  final SubscriptionSnapshot(:grant, :subscription) = snapshot;

  if (grant != null && (grant.isGift || grant.isComp)) return _grantSentence(grant, subscription);
  if (subscription == null) return null;

  final date = formatBillingDate(subscription.currentPeriodEnd);
  if (subscription.cancelAtPeriodEnd) return 'Ends on $date.';
  if (subscription.pendingPlan case final next?) {
    final on = subscription.pendingPlanAt == null ? date : formatBillingDate(subscription.pendingPlanAt!);
    return 'You keep ${planName(subscription.plan)} until $on, then move to ${planName(next)}.';
  }
  return switch (subscription.status) {
    'past_due' || 'unpaid' => 'Payment failed, so you\'re on Free until it goes through.',
    'canceled' => 'Ended $date.',
    _ => 'Renews on $date.',
  };
}

String _grantSentence(PlanGrant grant, SubscriptionRecord? subscription) {
  final plan = planName(grant.plan);
  final continuing = subscription == null ? '' : ' Your ${planName(subscription.plan)} subscription continues.';

  // A gift's expiry is the giver's next renewal, not an end date worth
  // naming — the sentence is the rule instead.
  if (grant.isGift) return '$plan, a gift from a friend — it runs as long as they keep their plan.$continuing';
  if (grant.expiresAt case final expires?) return '$plan on the house, until ${formatBillingDate(expires)}.';
  return '$plan on the house — yours with no end date.$continuing';
}
