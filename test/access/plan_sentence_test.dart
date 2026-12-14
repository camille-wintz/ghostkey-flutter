import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/access/plan_sentence.dart';
import 'package:ghostkey/access/plans.dart';
import 'package:ghostkey/server/dto/billing.dart';

const _end = '2026-12-12T10:00:00.000Z';

SubscriptionSnapshot _on(String status, {bool cancelled = false}) => SubscriptionSnapshot.fromJson({
  'plan': 'free',
  'subscription': {
    'plan': 'basic',
    'status': status,
    'cancel_at_period_end': cancelled,
    'current_period_end': _end,
  },
  'grant': null,
  'previous_grant': null,
});

void main() {
  final date = formatBillingDate(_end);

  test('a failed renewal says so, never a renewal date', () {
    for (final status in ['past_due', 'unpaid']) {
      expect(planSentence(_on(status)), startsWith('Payment failed'));
    }
  });

  test('an ended plan says when it ended', () => expect(planSentence(_on('canceled')), 'Ended $date.'));

  test('a live plan renews, or ends once cancelled', () {
    expect(planSentence(_on('active')), 'Renews on $date.');
    expect(planSentence(_on('active', cancelled: true)), 'Ends on $date.');
  });
}
