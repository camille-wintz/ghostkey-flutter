import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/account/suspension_notice.dart';
import 'package:ghostkey/server/dto/billing.dart';

AccessSnapshot _access(Object? refund) => AccessSnapshot.fromJson({
  'plan': 'free',
  'capabilities': <Object?>[],
  'suspension': {'id': 's1', 'reason': 'It breaks our terms.', 'at': '2026-12-14T10:00:00Z', 'refund': refund},
});

Future<void> _show(WidgetTester tester, Object? refund) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: SuspensionNotice(_access(refund).suspension!))));

void main() {
  test('an account in good standing has none', () {
    expect(
      AccessSnapshot.fromJson({'plan': 'free', 'capabilities': <Object?>[], 'suspension': null}).suspension,
      isNull,
    );
  });

  testWidgets('it gives the reason and what came back', (tester) async {
    await _show(tester, {'settled': true, 'amount_minor': 742, 'currency': 'EUR'});
    expect(find.text('It breaks our terms.'), findsOneWidget);
    expect(find.textContaining('refunded €7.42'), findsOneWidget);
  });

  testWidgets('a refund on its way promises no amount', (tester) async {
    await _show(tester, {'settled': false, 'amount_minor': null, 'currency': null});
    expect(find.textContaining("We're ending your subscription"), findsOneWidget);
  });

  testWidgets('an account that never paid reads nothing about money', (tester) async {
    await _show(tester, null);
    expect(find.textContaining('subscription'), findsNothing);
  });
}
