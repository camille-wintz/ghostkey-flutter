import 'package:flutter/material.dart';

import '../../app.dart';
import '../../ds/tokens.dart';
import 'auth_screen.dart';
import 'landing_screen.dart';

/// The app while nobody is signed in: the slides, then the form on the tab
/// that was asked for. Back from the form returns to the slides.
class SignedOutRoot extends StatefulWidget {
  const SignedOutRoot({super.key});

  @override
  State<SignedOutRoot> createState() => _SignedOutRootState();
}

class _SignedOutRootState extends State<SignedOutRoot> {
  AuthTab? _tab;

  void _show(AuthTab? tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final tab = _tab;
    return AnimatedSwitcher(
      duration: DsMotion.screenIn,
      child: tab == null
          ? LandingScreen(onSignIn: () => _show(AuthTab.signin), onSignUp: () => _show(AuthTab.signup))
          : HardwareBack(
              onBack: () => _show(null),
              child: AuthScreen(initialTab: tab, onBack: () => _show(null)),
            ),
    );
  }
}
