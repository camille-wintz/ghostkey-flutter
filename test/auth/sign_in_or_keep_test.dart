import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/auth/sign_in_or_keep.dart';
import 'package:ghostkey/server/dto/auth.dart';
import 'package:ghostkey/server/errors.dart';
import 'package:ghostkey/ui/button.dart';

const _session = AuthSession(
  accessToken: 'a',
  refreshToken: 'r',
  expiresAt: '',
  user: AuthUser(id: 'u', email: 'a@b.c', emailVerified: true),
);

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

void main() {
  late List<bool> asked;
  Object? outcome;

  Future<void> signIn(WidgetTester tester, {String refusal = 'account_deleting'}) async {
    asked = [];
    outcome = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => signInOrKeep(context, (keep) async {
              asked.add(keep);
              if (!keep) throw ServerError(refusal, 403);
              return _session;
            }).then<void>((s) => outcome = s, onError: (Object e) => outcome = e),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
  }

  testWidgets('keeping the account signs in again with the answer', (tester) async {
    await signIn(tester);
    expect(find.text('Keep your account?'), findsOneWidget);
    await tester.tap(_button('Keep my account'));
    await tester.pumpAndSettle();
    expect(asked, [false, true]);
    expect(outcome, _session);
  });

  testWidgets('declining never sends the answer', (tester) async {
    await signIn(tester);
    await tester.tap(_button('Cancel'));
    await tester.pumpAndSettle();
    expect(asked, [false]);
    expect((outcome! as ServerError).code, 'account_deleting');
  });

  testWidgets('any other refusal asks nothing', (tester) async {
    await signIn(tester, refusal: 'invalid_credentials');
    expect(find.text('Keep your account?'), findsNothing);
    expect((outcome! as ServerError).code, 'invalid_credentials');
  });
}
