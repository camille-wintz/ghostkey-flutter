import 'package:flutter/widgets.dart';

import '../../../ds/tokens.dart';

/// One thing said in the selection's tray. [aside] is the soft italic of
/// something under way or nothing to do; plain is why something failed.
class TrayLine extends StatelessWidget {
  const TrayLine(this.text, {super.key, this.aside = false});
  final String text;
  final bool aside;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        text,
        style: aside
            ? DsStyle.prose(DsText.prose, color: Ds.low).copyWith(fontStyle: FontStyle.italic)
            : DsStyle.ui(DsText.ui, color: Ds.mid),
      ),
    ),
  );
}
