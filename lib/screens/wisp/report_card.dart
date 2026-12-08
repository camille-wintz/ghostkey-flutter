import 'package:flutter/material.dart';

import '../../ui/surface.dart';

/// The panel a report's parts sit on.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Surface(padding: padding, child: child),
  );
}
