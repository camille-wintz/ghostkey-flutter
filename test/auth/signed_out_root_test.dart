import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/screens/auth/auth_screen.dart';
import 'package:ghostkey/screens/auth/landing_slides.dart';
import 'package:ghostkey/screens/auth/signed_out_root.dart';

// The signed-out app: slides first, the form on the tab asked for, and back.

Future<void> _open(WidgetTester tester, {Size size = const Size(390, 844), double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: SignedOutRoot())));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a swipe and a dot both change the page', (tester) async {
    await _open(tester);
    expect(find.text('Your writing studio'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Polish every line'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('See your world on a map'));
    await tester.pumpAndSettle();
    expect(find.text('See your world on a map'), findsOneWidget);
  });

  testWidgets('each door opens the form on its own tab, and back returns', (tester) async {
    await _open(tester);

    await tester.tap(find.text('CREATE AN ACCOUNT'));
    await tester.pumpAndSettle();
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your writing studio'), findsOneWidget);
  });

  testWidgets('no page overflows on a small phone with large text', (tester) async {
    await _open(tester, size: const Size(320, 568), textScale: 1.6);
    for (final slide in landingSlides.skip(1)) {
      await tester.fling(find.byType(PageView), const Offset(-250, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(slide.title), findsOneWidget);
    }
  });
}
