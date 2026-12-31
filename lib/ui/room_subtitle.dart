import 'package:flutter/material.dart';

import '../ds/tokens.dart';

/// A title bar's subtitle as plain text, uppercased the way the eyebrow is.
class RoomSubtitle extends StatelessWidget {
  const RoomSubtitle(this.text, {super.key, this.color});
  final String text;

  /// Lighter than the eyebrow's own where the bar lies on a picture.
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: DsStyle.eyebrow(color: color).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );
}
