import 'package:flutter/material.dart';

import '../../ds/tokens.dart';
import '../../ui/button.dart';
import 'map_panel.dart';

/// Before the book's first reading: what it shows, and the press that reads it.
class WhoFirstRead extends StatelessWidget {
  const WhoFirstRead({
    super.key,
    required this.running,
    required this.step,
    required this.error,
    required this.onRead,
    required this.nav,
  });
  final bool running;
  final String? step;
  final String? error;
  final VoidCallback onRead;
  final Widget nav;

  @override
  Widget build(BuildContext context) => MapPanel(
    nav: nav,
    children: [
      const MapPanelHead(
        title: 'Where is everyone?',
        line: 'Your chapters are read once to find where each one leaves your characters, then shown on this map.',
      ),
      if (error case final error?) MapQuiet(error, color: Ds.attention300),
      if (running)
        MapQuiet(step ?? 'Finding the places in your book…', color: Ds.accent300)
      else
        GkButton(label: 'Read my chapters', onPressed: onRead, wide: true, lit: true),
    ],
  );
}
