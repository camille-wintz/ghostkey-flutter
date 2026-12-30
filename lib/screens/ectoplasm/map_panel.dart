import 'package:flutter/material.dart';

import '../../ds/tokens.dart';

/// The one panel over a map: its parts [gap] apart, scrolling when they are
/// taller than the page can spare, and the views' switch kept under them.
class MapPanel extends StatelessWidget {
  const MapPanel({super.key, required this.children, this.gap = 10, this.nav});
  final List<Widget> children;
  final double gap;
  final Widget? nav;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Ds.panel.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(DsGeom.radius),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(14, 14, 14, nav == null ? 14 : gap),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: children,
            ),
          ),
        ),
        if (nav case final nav?) Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8), child: nav),
      ],
    ),
  );
}

/// The panel's one big line, a soft one under it, and what can be pressed
/// beside them.
class MapPanelHead extends StatelessWidget {
  const MapPanelHead({super.key, required this.title, this.line, this.actions = const []});
  final String title;
  final String? line;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: DsStyle.prose(DsText.title)),
            ),
            if (line case final line?)
              Text(
                line,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DsStyle.ui(const DsStep(14, 20), color: Ds.mid),
              ),
          ],
        ),
      ),
      ...actions,
    ],
  );
}

/// A quiet sentence in a panel: nothing here yet, or a word on what is.
class MapQuiet extends StatelessWidget {
  const MapQuiet(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(text, style: DsStyle.ui(const DsStep(14, 20), color: color ?? Ds.mid));
}
