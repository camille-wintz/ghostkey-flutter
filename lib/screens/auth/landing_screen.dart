import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import 'landing_dots.dart';
import 'landing_header.dart';
import 'landing_slide_page.dart';
import 'landing_slides.dart';

/// What someone signed out opens the app on: what Ghostkey does, a swipe at a
/// time, with the way to sign up on every page.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key, required this.onSignIn, required this.onSignUp});
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _pages = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) return _pages.jumpToPage(page);
    _pages.animateToPage(page, duration: const Duration(milliseconds: 320), curve: const Cubic(0.2, 0.8, 0.2, 1));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Ds.void_,
    body: SafeArea(
      child: Column(
        children: [
          LandingHeader(onSignIn: widget.onSignIn),
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: landingSlides.length,
              onPageChanged: (page) => setState(() => _current = page),
              itemBuilder: (context, i) =>
                  LandingSlidePage(slide: landingSlides[i], onSignUp: widget.onSignUp, hero: i == 0),
            ),
          ),
          LandingDots(current: _current, onPick: _goTo),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
