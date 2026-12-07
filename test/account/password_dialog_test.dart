import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/account/password_dialog.dart';
import 'package:ghostkey/server/dto/auth.dart';
import 'package:ghostkey/ui/button.dart';

Finder _button(String label) => find.byWidgetPredicate((w) => w is GkButton && w.label == label);

Future<void> _open(
  WidgetTester tester, {
  required SignInMethods methods,
  Future<void> Function(String email)? sendLink,
  Future<void> Function()? remove,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPasswordDialog(
            context,
            email: 'a@b.c',
            load: () async => methods,
            sendLink: sendLink ?? (_) async {},
            remove: remove ?? () async {},
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a password-only account can reset but not remove', (tester) async {
    String? sentTo;
    await _open(
      tester,
      methods: const SignInMethods(hasPassword: true, googleLinked: false),
      sendLink: (email) async => sentTo = email,
    );
    expect(find.text('Reset your password'), findsOneWidget);
    expect(_button('Remove password'), findsNothing);

    await tester.tap(_button('Email me a reset link'));
    await tester.pumpAndSettle();
    expect(sentTo, 'a@b.c');
    expect(find.textContaining('A link is on its way'), findsOneWidget);
    expect(_button('Email me a reset link'), findsNothing);
  });

  testWidgets('a Google account with a password can remove it', (tester) async {
    var removed = false;
    await _open(
      tester,
      methods: const SignInMethods(hasPassword: true, googleLinked: true),
      remove: () async => removed = true,
    );
    await tester.tap(_button('Remove password'));
    await tester.pumpAndSettle();
    expect(removed, isTrue);
    expect(find.text('You sign in with Google'), findsOneWidget);
    expect(_button('Remove password'), findsNothing);
    expect(_button('Email me a link'), findsOneWidget);
  });
}
